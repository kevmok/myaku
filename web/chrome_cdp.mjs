// Node 22 only. Every run gets a new profile, a loopback origin and a real tab.
import { spawn } from 'node:child_process'
import { once } from 'node:events'
import { mkdtemp, rm } from 'node:fs/promises'
import { createServer } from 'node:http'
import { tmpdir } from 'node:os'
import { join } from 'node:path'

const defaultChrome = process.platform === 'darwin'
  ? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
  : process.platform === 'win32' ? 'chrome.exe' : 'google-chrome'

async function bounded(promise, ms, label) {
  let timer
  try {
    return await Promise.race([promise, new Promise((_, reject) => {
      timer = setTimeout(() => reject(new Error(label + ' timed out')), ms)
    })])
  } finally {
    clearTimeout(timer)
  }
}

function connect(socket, logs) {
  const pending = new Map()
  let id = 0
  socket.addEventListener('close', () => {
    for (const request of pending.values()) request.reject(new Error('Chrome disconnected'))
    pending.clear()
  })
  socket.addEventListener('message', ({ data }) => {
    const { id, method, params, result, error } = JSON.parse(data)
    if (method === 'Runtime.consoleAPICalled') {
      logs.push({ type: params.type, args: params.args.map(a => a.value ?? a.description) })
    } else if (method === 'Runtime.exceptionThrown') {
      logs.push({ type: 'exception', detail: params.exceptionDetails })
    }
    const request = pending.get(id)
    if (!request) return
    pending.delete(id)
    if (error) request.reject(new Error(error.message))
    else request.resolve(result)
  })
  return (method, params = {}) => bounded(new Promise((resolve, reject) => {
    pending.set(++id, { resolve, reject })
    socket.send(JSON.stringify({ id, method, params }))
  }), 30000, method)
}

// handler is a node:http request listener. run receives { origin, evaluate,
// send, logs }. evaluate awaits page promises and returns JSON by value.
export async function withChrome(handler, run, { chrome = process.env.CHROME_BIN || defaultChrome, args = [] } = {}) {
  const profile = await mkdtemp(join(tmpdir(), 'myaku-chrome-'))
  const server = createServer(handler)
  let child, socket, exited
  const logs = []
  try {
    server.listen(0, '127.0.0.1')
    await once(server, 'listening')
    const origin = 'http://127.0.0.1:' + server.address().port
    child = spawn(chrome, [
      '--headless=new', '--remote-debugging-port=0', '--user-data-dir=' + profile,
      '--no-first-run', '--no-default-browser-check', '--disable-background-networking',
      ...args, 'about:blank',
    ], { stdio: ['ignore', 'ignore', 'pipe'] })
    exited = new Promise(resolve => child.once('close', resolve))
    let stderr = ''
    const endpoint = await bounded(new Promise((resolve, reject) => {
      child.once('error', reject)
      child.once('exit', () => reject(new Error('Chrome exited during startup ' + stderr)))
      child.stderr.setEncoding('utf8').on('data', chunk => {
        stderr = (stderr + chunk).slice(-4096)
        const match = stderr.match(/DevTools listening on ws:\/\/127\.0\.0\.1:(\d+)\//)
        if (match) resolve('http://127.0.0.1:' + match[1])
      })
    }), 20000, 'Chrome startup')
    const tabs = await fetch(endpoint + '/json/list', { signal: AbortSignal.timeout(5000) }).then(r => r.json())
    const tab = tabs.find(t => t.type === 'page')
    if (!tab) throw new Error('Chrome has no page target')
    socket = new WebSocket(tab.webSocketDebuggerUrl)
    await bounded(once(socket, 'open'), 5000, 'CDP connect')
    const send = connect(socket, logs)
    await send('Runtime.enable')
    const evaluate = async expression => {
      const { result, exceptionDetails } = await send('Runtime.evaluate', {
        expression, awaitPromise: true, returnByValue: true,
      })
      if (exceptionDetails) throw new Error(exceptionDetails.exception?.description ?? exceptionDetails.text)
      return result.value
    }
    // Attach before navigation so initialization errors and console calls
    // are visible even for pages with eager scripts.
    await send('Page.enable')
    const loaded = new Promise(resolve => {
      function onMessage({ data }) {
        if (JSON.parse(data).method !== 'Page.loadEventFired') return
        socket.removeEventListener('message', onMessage)
        resolve()
      }
      socket.addEventListener('message', onMessage)
    })
    const navigation = await send('Page.navigate', { url: origin + '/' })
    if (navigation.errorText) throw new Error(navigation.errorText)
    await bounded(loaded, 15000, 'page load')
    return await run({ origin, evaluate, send, logs })
  } catch (error) {
    if (logs.length) error.message += '\nChrome ' + JSON.stringify(logs)
    throw error
  } finally {
    socket?.close()
    if (child?.pid && child.exitCode === null) {
      child.kill('SIGTERM')
      await bounded(exited, 3000, 'Chrome shutdown').catch(async () => {
        child.kill('SIGKILL')
        await exited
      })
    }
    server.close()
    server.closeAllConnections()
    await rm(profile, { recursive: true, force: true, maxRetries: 5 })
  }
}
