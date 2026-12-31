# Optional GameNetworkingSockets provider

The feature gate is workspace membership plus an explicit dependency on
`platform.gns_native`. The default platform and player have no Valve imports.
`platform.gns_availability()` reports unavailable and `GnsTransport.open_native`
fails with `.InvalidProfile` without acquiring a socket. Only an explicit
`open_with_udp_fallback` call enables best-effort loopback UDP.

## Check the provider with Blood 0.0.28

Blood requires both ends of a local path dependency to belong to the same
workspace. From the checkout root, create a temporary opt-in workspace.
The default workspace, lockfile and shipping allowlists stay unchanged.

```sh
unset BLOOD_TOOLCHAIN_ACTIVE
eval "$(tools/sdl3_pin.sh --env)"
export PATH="/opt/homebrew/opt/lld/bin:$PATH"
stage="$(mktemp -d)"
cp -R package.blood package.lock blood-lint.json pkg apps tests tools "$stage/"
awk '{print} /"pkg\/platform"$/ {print "        \"pkg/platform/gns_native\""}' \
    workspace.blood > "$stage/workspace.blood"
(
    cd "$stage" || exit 1
    blood check --frozen pkg/platform/gns_native &&
    blood lint --frozen pkg/platform/gns_native &&
    blood test --frozen --engine vm pkg/platform/gns_native -k 'flat ABI record'
)
blood test --frozen --release --engine native pkg/platform/gns_ffi_tests.blood
```

These checks cover the provider's types, record sizes, selected offsets,
IPv4 mapping and the session state machine against a deterministic service.
They give no evidence of actual Valve message delivery or Steam relay access.

## Link and exercise a prebuilt library

Use a 64-bit little-endian desktop build of standalone GameNetworkingSockets
v1.4.1 with the v009 flat exports in [package.blood](package.blood).
Check the [flat declarations](https://github.com/ValveSoftware/GameNetworkingSockets/blob/v1.4.1/include/steam/steamnetworkingsockets_flat.h),
[record layouts](https://github.com/ValveSoftware/GameNetworkingSockets/blob/v1.4.1/include/steam/steamnetworkingtypes.h)
and [actual exports](https://github.com/ValveSoftware/GameNetworkingSockets/blob/v1.4.1/src/steamnetworkingsockets/clientlib/steamnetworkingsockets_flat.cpp).
For metrics the implementation exports the five-argument
`GetConnectionRealTimeStatus` bool wrapper. The header still lists the older
`GetQuickConnectionStatus`. A missing symbol or library is a link error.

Install the prebuilt library and its dependencies on the linker and runtime
search paths. For example, on macOS, with the temporary workspace above and
`GNS_LIB` pointing at the directory containing `libGameNetworkingSockets.dylib`:

```sh
(
    cd "$stage" || exit 1
    export LIBRARY_PATH="$GNS_LIB:$LIBRARY_PATH"
    export DYLD_LIBRARY_PATH="$GNS_LIB:$DYLD_LIBRARY_PATH"
    blood test --frozen --release --engine native pkg/platform/gns_native
)
```

On Linux use a loader-visible `libGameNetworkingSockets.so`. On Windows
use `GameNetworkingSockets.lib` and put the DLL and its dependencies on PATH.
The linked test uses both in-process and network loopback socket pairs to
check all three send modes, receive metadata, release and disconnect. It
requires no Steam login. Sends use the exact flags 0, 5 and 8. On receive,
[Valve defines only the Reliable bit](https://github.com/ValveSoftware/GameNetworkingSockets/blob/v1.4.1/include/steam/steamnetworkingtypes.h#L890-L893).
An in-process pair can echo 5 for UnreliableNoDelay while loopback returns
0. Both paths report 0 for unreliable and 8 for reliable messages.

## Application use

In an opt-in workspace, grant the application direct dependencies on
`platform` and `platform.gns_native` with `allow_ffi: true` and the relevant
capabilities. The root providing `std.Unsafe` needs its own `ffi: Ffi {}`.
The provider confines pointer reads to the native message copy. At the root
use `provide { std.Unsafe, platform.gns_native.Host }` and check
`platform.gns_native.gns_availability()` for the compiled ABI target.
Initialization and connection can still fail.

Open one process-wide outbound `platform.GnsNativeSession.open(config, remote)`
and immediately `defer session.shutdown()`. Poll while connecting, inspect
`connection_metrics()`, and drain `recv()` between polls. Use `disconnect()`
to close and `reconnect()` to obtain a fresh handle and epoch. The direct-IP
session needs a peer accepting connections. The raw layer also exposes
listen-socket creation and teardown. This package supplies no matchmaking,
incoming connection policy, or Steam Datagram Relay.

For separate dev UDP sessions, provision a fresh random 128-bit token per
peer pair out of band. Register it on both ends with
`register_authenticated_peer`. Address changes require explicit
`set_auth_policy(UdpAuthPolicy { allow_nat_rebind: true })` on the receiver.
The tag covers the header, sequence and payload. It provides neither
confidentiality nor proof of the source address. Rotate the token when
recreating endpoints or exhausting the sequence space. Blood's cryptography
is unaudited and this mode is for controlled development networks.
