import Testing

/// Parent suite for every suite that uses `StubURLProtocol`.
/// `.serialized` only orders tests within a suite (it is inherited by nested suites); separate
/// top-level suites would still run in parallel and overwrite the stub's shared static state.
@Suite(.serialized)
enum SerializedStubbedNetworkTests {}
