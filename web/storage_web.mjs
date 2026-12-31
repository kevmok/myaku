const database = 'myaku_saves_v1';
const validSlot = /^[A-Za-z0-9_-]{1,96}$/;

export class MyakuStorageError extends Error {
  constructor(name, cause) {
    super(name, { cause });
    this.name = name;
  }
}

function failure(error) {
  if (error instanceof MyakuStorageError) return error;
  if (error?.name === 'QuotaExceededError' || error?.code === 22) {
    return new MyakuStorageError('QuotaExceeded', error);
  }
  return new MyakuStorageError('StorageUnavailable', error);
}

function validate(slot) {
  if (typeof slot !== 'string' || !validSlot.test(slot)) {
    throw new MyakuStorageError('InvalidSlotName');
  }
}

function crc32(bytes) {
  let crc = -1;
  for (const byte of bytes) {
    crc ^= byte;
    for (let i = 0; i < 8; i++) crc = (crc >>> 1) ^ ((crc & 1) ? 0xedb88320 : 0);
  }
  return ~crc >>> 0;
}

// MYSV | schema u8 | ASCII name length u8 | payload length u32le | name | payload | CRC32le
function encode(slot, data) {
  if (!ArrayBuffer.isView(data) && !(data instanceof ArrayBuffer)) {
    throw new TypeError('Expected a binary save payload');
  }
  const payload = ArrayBuffer.isView(data)
    ? new Uint8Array(data.buffer, data.byteOffset, data.byteLength)
    : new Uint8Array(data);
  const bytes = new Uint8Array(14 + slot.length + payload.length);
  const view = new DataView(bytes.buffer);
  bytes.set([77, 89, 83, 86, 1, slot.length]);
  view.setUint32(6, payload.length, true);
  bytes.set(new TextEncoder().encode(slot), 10);
  bytes.set(payload, 10 + slot.length);
  view.setUint32(bytes.length - 4, crc32(bytes.subarray(0, -4)), true);
  return bytes;
}

function decode(slot, bytes) {
  if (!(bytes instanceof Uint8Array) || bytes.length < 14 + slot.length) {
    throw new MyakuStorageError('CorruptSlot');
  }
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  if (view.getUint32(0) !== 0x4d595356 || bytes[4] !== 1 || bytes[5] !== slot.length ||
      view.getUint32(6, true) !== bytes.length - 14 - slot.length ||
      !new TextEncoder().encode(slot).every((byte, i) => bytes[10 + i] === byte) ||
      view.getUint32(bytes.length - 4, true) !== crc32(bytes.subarray(0, -4))) {
    throw new MyakuStorageError('CorruptSlot');
  }
  return bytes.slice(10 + slot.length, -4);
}

async function write(handle, bytes) {
  const stream = await handle.createWritable();
  try {
    await stream.write(bytes);
    await stream.close();
  } catch (error) {
    await stream.abort().catch(() => {});
    throw error;
  }
}

async function read(handle) {
  return new Uint8Array(await (await handle.getFile()).arrayBuffer());
}

async function publish(dir, name, staged, bytes) {
  if (typeof staged.move === 'function') {
    try {
      return await staged.move(name);
    } catch (error) {
      if (error.name !== 'NotSupportedError') throw error;
    }
  }
  // createWritable commits its swap file only on successful close. On a first
  // save, getFileHandle itself creates a placeholder before we can write.
  const handle = await dir.getFileHandle(name, { create: true });
  try {
    await write(handle, bytes);
  } catch (error) {
    const file = await handle.getFile().catch(() => null);
    if (file?.size === 0) await dir.removeEntry(name).catch(() => {});
    throw error;
  }
}

async function opfs(dir, action, slot, bytes) {
  const name = slot + '.sav';
  switch (action) {
    case 'list': {
      const slots = [];
      for await (const [file, entry] of dir.entries()) {
        if (entry.kind === 'file' && file.endsWith('.sav') && validSlot.test(file.slice(0, -4))) {
          slots.push(file.slice(0, -4));
        }
      }
      return slots.sort();
    }
    case 'load':
      try {
        return decode(slot, await read(await dir.getFileHandle(name)));
      } catch (error) {
        if (error.name === 'NotFoundError') return null;
        throw error;
      }
    case 'delete':
      try {
        await dir.removeEntry(name);
      } catch (error) {
        if (error.name !== 'NotFoundError') throw error;
      }
      return;
    case 'save':
      if (!navigator.locks) return stageAndPublish(dir, slot, bytes);
      return navigator.locks.request(database, { mode: 'shared' }, () => stageAndPublish(dir, slot, bytes));
  }
}

async function stageAndPublish(dir, slot, bytes) {
  const tmp = crypto.randomUUID() + '.tmp';
  const staged = await dir.getFileHandle(tmp, { create: true });
  try {
    await write(staged, bytes);
    decode(slot, await read(staged));
    await publish(dir, slot + '.sav', staged, bytes);
  } finally {
    await dir.removeEntry(tmp).catch(() => {});
  }
}

function openDatabase(factory) {
  return new Promise((resolve, reject) => {
    const request = factory.open(database, 1);
    request.onupgradeneeded = () => request.result.createObjectStore('slots');
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error);
  });
}

async function indexed(factory, action, slot, bytes) {
  const db = await openDatabase(factory);
  try {
    const result = await new Promise((resolve, reject) => {
      const mode = action === 'save' || action === 'delete' ? 'readwrite' : 'readonly';
      const tx = db.transaction('slots', mode);
      const store = tx.objectStore('slots');
      let request;
      tx.oncomplete = () => resolve(request.result);
      tx.onabort = () => reject(tx.error ?? request?.error);
      try {
        switch (action) {
          case 'save': request = store.put(bytes, slot); break;
          case 'load': request = store.get(slot); break;
          case 'delete': request = store.delete(slot); break;
          case 'list': request = store.getAllKeys(); break;
        }
      } catch (error) {
        tx.abort();
        reject(error);
      }
    });
    if (action === 'load') return result === undefined ? null : decode(slot, result);
    if (action === 'list') return result.filter(key => typeof key === 'string' && validSlot.test(key));
  } finally {
    db.close();
  }
}

// Saves share this lock and cleanup takes it exclusively, so a staged file seen
// under the exclusive lock belongs to a page that died, not to another tab.
async function sweepStaged(dir) {
  await navigator.locks?.request(database, { ifAvailable: true }, async lock => {
    if (!lock) return;
    const staged = [];
    for await (const [file, entry] of dir.entries()) {
      if (entry.kind === 'file' && file.endsWith('.tmp')) staged.push(file);
    }
    for (const file of staged) await dir.removeEntry(file);
  });
}

// Some browsers have OPFS but can only write it from a worker.
function canWriteOpfs(storage) {
  return typeof storage?.getDirectory === 'function' && typeof FileSystemFileHandle !== 'undefined' &&
    typeof FileSystemFileHandle.prototype?.createWritable === 'function';
}

async function selectBackend(options) {
  const storage = 'storage' in options ? options.storage : navigator.storage;
  if (canWriteOpfs(storage)) {
    try {
      const root = await storage.getDirectory();
      const dir = await root.getDirectoryHandle(database, { create: true });
      // Leftover files waste quota but never block saving.
      await sweepStaged(dir).catch(() => {});
      return { name: 'opfs', run: opfs.bind(null, dir) };
    } catch (error) {
      // Policy denies OPFS for good, as in some private windows. After any other
      // failure, falling back would hide this session's saves from the next one.
      if (error?.name !== 'SecurityError') throw error;
    }
  }
  const factory = 'indexedDB' in options ? options.indexedDB : globalThis.indexedDB;
  if (!factory) throw new MyakuStorageError('StorageUnavailable');
  return { name: 'indexedDB', run: indexed.bind(null, factory) };
}

// Backend selection is lazy so invalid names never touch browser storage.
// Pass { storage: null } to force IndexedDB. A missing slot loads as null.
export class MyakuWebStorage {
  constructor(options = {}) {
    this.options = options;
  }

  // Keep a backend for the session, but let the next call retry a failed selection.
  select() {
    const selection = this.selection ??= selectBackend(this.options);
    selection.catch(() => { if (this.selection === selection) this.selection = undefined; });
    return selection;
  }

  async run(action, slot, data) {
    if (action !== 'list') validate(slot);
    const bytes = action === 'save' ? encode(slot, data) : undefined;
    try {
      const backend = await this.select();
      this.backend = backend.name;
      return await backend.run(action, slot, bytes);
    } catch (error) {
      throw failure(error);
    }
  }

  save(slot, data) { return this.run('save', slot, data); }
  load(slot) { return this.run('load', slot); }
  delete(slot) { return this.run('delete', slot); }
  list() { return this.run('list'); }
}
