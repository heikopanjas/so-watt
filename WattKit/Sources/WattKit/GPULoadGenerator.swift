import Metal

/// Drives the GPU with a Metal compute kernel of long multiply-add chains.
public struct GPULoadGenerator: LoadGenerator {
    private static let kernelName = "wattKitLoad"
    private static let threadCount = 1 << 20
    private static let source = """
        #include <metal_stdlib>
        using namespace metal;

        kernel void wattKitLoad(device float *data [[buffer(0)]], uint id [[thread_position_in_grid]]) {
            float value = data[id];
            for (uint i = 0; i < 4096; i++) {
                value = fma(value, 0.999999f, 0.000001f);
            }
            data[id] = value;
        }
        """

    public init() {}

    /// Returns the number of completed kernel dispatches.
    /// - Throws: ``GPULoadError/metalUnavailable`` when a Metal object cannot be created.
    public func run(for duration: Duration) throws -> Int {
        let device = try unwrap(MTLCreateSystemDefaultDevice(), or: GPULoadError.metalUnavailable)
        let queue = try unwrap(device.makeCommandQueue(), or: GPULoadError.metalUnavailable)
        let function = try unwrap(try device.makeLibrary(source: Self.source, options: nil).makeFunction(name: Self.kernelName), or: GPULoadError.metalUnavailable)
        let pipeline = try device.makeComputePipelineState(function: function)
        let buffer = try unwrap(device.makeBuffer(length: Self.threadCount * MemoryLayout<Float>.stride, options: .storageModePrivate), or: GPULoadError.metalUnavailable)
        let grid = MTLSize(width: Self.threadCount, height: 1, depth: 1)
        let group = MTLSize(width: pipeline.maxTotalThreadsPerThreadgroup, height: 1, depth: 1)

        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: duration)
        var dispatches = 0
        repeat {
            let commands = try unwrap(queue.makeCommandBuffer(), or: GPULoadError.metalUnavailable)
            let encoder = try unwrap(commands.makeComputeCommandEncoder(), or: GPULoadError.metalUnavailable)
            encoder.setComputePipelineState(pipeline)
            encoder.setBuffer(buffer, offset: 0, index: 0)
            encoder.dispatchThreads(grid, threadsPerThreadgroup: group)
            encoder.endEncoding()
            commands.commit()
            commands.waitUntilCompleted()
            dispatches += 1
        } while clock.now < deadline

        return dispatches
    }
}
