//
//  Renderer.swift
//  LoadUSD
//
//  Created by GH on 1/5/26.
//

import SwiftUI
import MetalKit

class Renderer: NSObject, MTKViewDelegate {
    let device: MTLDevice
    
    // MARK: - Command Queue
    let commandQueue: MTL4CommandQueue
    let commandBuffer: MTL4CommandBuffer
    let commandAllocator: MTL4CommandAllocator
    let residencySet: MTLResidencySet
    
    // MARK: - Buffers
    var uniformsBuffer: MTLBuffer
    var uniformIndex = 0
    
    // MARK: - State
    let pipelineState: MTLRenderPipelineState
    let argumentTable: MTL4ArgumentTable
    let depthState: MTLDepthStencilState
    
    let light = Light(
        direction: SIMD3<Float>(1, -1, -1),
        color: SIMD3<Float>(1, 1, 1)
    )
    let camera = Camera(
        position: SIMD3<Float>(0, 10, 15), // 调整了一下相机位置
        target: SIMD3<Float>(0, 0, 0),
        up: SIMD3<Float>(0, 1, 0)
    )
    var entities: [Entity] = []
    var timer: Float = 0
    
    init(device: MTLDevice) throws {
        self.device = device
        
        let asset = AssetsLoader.loadAssets(named: "Hammer", ext: "usdz", device: device)!
        for i in 0..<asset.count {
            let object = asset.object(at: i)
            entities.append(Entity(object: object, device: device))
        }
        
        // MARK: - Buffers
        self.uniformsBuffer = device.makeBuffer(
            length: MemoryLayout<Uniforms>.size
        )!
        
        // 参数表
        let argTableDescriptor = MTL4ArgumentTableDescriptor()
        argTableDescriptor.maxBufferBindCount = 2
        self.argumentTable = try device.makeArgumentTable(descriptor: argTableDescriptor)
        self.argumentTable.setAddress(uniformsBuffer.gpuAddress, index: 1)
        
        
        // MARK: - Load Shaders
        let library = device.makeDefaultLibrary()!
        
        // 顶点着色器
        let vertexFunctionDescriptor       = MTL4LibraryFunctionDescriptor()
        vertexFunctionDescriptor.library   = library
        vertexFunctionDescriptor.name      = "vertex_main"
        
        // 片元着色器
        let fragmentFunctionDescriptor     = MTL4LibraryFunctionDescriptor()
        fragmentFunctionDescriptor.library = library
        fragmentFunctionDescriptor.name    = "fragment_main"
        
        
        // MARK: - Descriptor
        // 渲染管线描述符
        let pipelineDescriptor = MTL4RenderPipelineDescriptor()
        pipelineDescriptor.vertexFunctionDescriptor        = vertexFunctionDescriptor
        pipelineDescriptor.fragmentFunctionDescriptor      = fragmentFunctionDescriptor
        pipelineDescriptor.vertexDescriptor                = .defaultLayout
        pipelineDescriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
        
        // 深度模板描述符
        let depthStateDescriptor = MTLDepthStencilDescriptor()
        depthStateDescriptor.depthCompareFunction = .less
        depthStateDescriptor.isDepthWriteEnabled = true
        
        
        // MARK: - Residency Allocation Collection
        var allocations: [MTLAllocation] = []
        allocations.append(uniformsBuffer)
        
        for entity in entities {
            for mesh in entity.meshes {
                allocations.append(contentsOf: mesh.vertexBuffers)
                for submesh in mesh.submeshes {
                    allocations.append(submesh.indexBuffer)
                }
            }
        }
        
        
        // MARK: - State
        // 创建渲染管线状态
        self.pipelineState = try device
            .makeCompiler(descriptor: MTL4CompilerDescriptor())
            .makeRenderPipelineState(descriptor: pipelineDescriptor)
        self.depthState = device
            .makeDepthStencilState(descriptor: depthStateDescriptor)!
        // 持久化资源
        self.residencySet = try device
            .makeResidencySet(descriptor: MTLResidencySetDescriptor())
        self.residencySet.addAllocations(allocations)
        self.residencySet.commit()
        
        
        // MARK: - Command Queue
        self.commandQueue = device.makeMTL4CommandQueue()!
        self.commandBuffer = device.makeCommandBuffer()!
        self.commandAllocator = device.makeCommandAllocator()!
        // 绑定至命令队列
        self.commandQueue.addResidencySet(residencySet)
        
        super.init()
    }
    
    func draw(in view: MTKView) {
        guard let drawable = view.currentDrawable else { return }
        timer += 0.005
        uniformIndex = 0
        
        // MARK: - 更新 Uniforms
        let aspect = view.drawableSize.width / view.drawableSize.height
        let viewMatrix = lookAt(
            eye: camera.position,
            target: camera.target,
            up: camera.up
        )
        let projectionMatrix = perspective(
            aspect: Float(aspect),
            fovy: .pi / 3,
            near: 0.1,
            far: 1000
        )
        
        // MARK: - 开始命令编码 Begin Command Buffer
        self.commandQueue.waitForDrawable(drawable)
        self.commandAllocator.reset()
        self.commandBuffer.beginCommandBuffer(allocator: commandAllocator)
        
        
        // MARK: - Render Pass
        guard let mtl4RenderPassDescriptor = view.currentMTL4RenderPassDescriptor else { return }
        mtl4RenderPassDescriptor.colorAttachments[0].clearColor  = MTLClearColor(red: 0.2, green: 0.2, blue: 0.25, alpha: 1.0)
        
        
        // MARK: - Begin Render Encoder
        guard let renderEncoder = commandBuffer.makeRenderCommandEncoder(
            descriptor: mtl4RenderPassDescriptor,
            options: MTL4RenderEncoderOptions()
        ) else { return }
        
        
        // MARK: - Setup State
        renderEncoder.setRenderPipelineState(pipelineState)
        renderEncoder.setDepthStencilState(depthState)
        renderEncoder.setArgumentTable(argumentTable, stages: [.vertex, .fragment])
        
        
        // MARK: - Draw
        for entity in entities {
            entity.transform.rotation = SIMD3<Float>(0, timer, 0)
            renderEntity(
                entity,
                renderEncoder: renderEncoder,
                viewMatrix: viewMatrix,
                projectionMatrix: projectionMatrix
            )
        }
        
        // MARK: - End Render Encoder
        renderEncoder.endEncoding()
        
        
        // MARK: - End Command Buffer
        self.commandBuffer.endCommandBuffer()
        self.commandQueue.commit([commandBuffer], options: nil)
        self.commandQueue.signalDrawable(drawable)
        drawable.present()
    }
    
    func renderEntity(
        _ entity: Entity,
        renderEncoder: MTL4RenderCommandEncoder,
        viewMatrix: float4x4,
        projectionMatrix: float4x4
    ) {
        for mesh in entity.meshes {
            guard !mesh.vertexBuffers.isEmpty else { continue }
            let modelMatrix = entity.transform.modelMatrix * mesh.transform
            let offset = uniformIndex * MemoryLayout<Uniforms>.stride
            uniformIndex += 1
            
            updateUniforms(
                uniformsBuffer,
                offset: offset,
                modelMatrix: modelMatrix,
                viewMatrix: viewMatrix,
                projectionMatrix: projectionMatrix
            )
            
            // 使用之前记录的 mesh.vertexBufferOffsets[0]
            let vertexBufferAddress = mesh.vertexBuffers[0].gpuAddress + UInt64(mesh.vertexBufferOffsets[0])
            argumentTable.setAddress(vertexBufferAddress, index: 0)
            // 使用上方计算的此次循环中 UniformsBuffer 的 offset
            let uniformsBufferAddress = uniformsBuffer.gpuAddress + UInt64(offset)
            argumentTable.setAddress(uniformsBufferAddress, index: 1)
            
            for submesh in mesh.submeshes {
                let indexBufferAddress = submesh.indexBuffer.gpuAddress + UInt64(submesh.indexBufferOffset)
                let indexBufferLength = submesh.indexBuffer.length - submesh.indexBufferOffset
                
                renderEncoder.drawIndexedPrimitives(
                    primitiveType: .triangle,
                    indexCount: submesh.indexCount,
                    indexType: submesh.indexType,
                    indexBuffer: indexBufferAddress,
                    indexBufferLength: indexBufferLength
                )
            }
        }
    }
    
    func updateUniforms(
        _ uniformBuffer: MTLBuffer,
        offset: Int,
        modelMatrix: float4x4,
        viewMatrix: float4x4,
        projectionMatrix: float4x4
    ) {
        // 模型坐标 -> 世界坐标 -> 视图坐标 -> 裁剪坐标
        let mvpMatrix = projectionMatrix * viewMatrix * modelMatrix
        let normalMatrix = normalMatrix(modelMatrix: modelMatrix)
        
        var uniforms = Uniforms(
            mvpMatrix: mvpMatrix,
            normalMatrix: normalMatrix,
            light: light
        )
        
        // 复制到 GPU 缓冲区
        memcpy(uniformBuffer.contents().advanced(by: offset), &uniforms, MemoryLayout<Uniforms>.stride)
    }
    
    func normalMatrix(modelMatrix: float4x4) -> float3x3 {
        let inverseTranspose = modelMatrix.inverse.transpose
        let normalMatrix = float3x3(
            SIMD3<Float>(inverseTranspose.columns.0.x, inverseTranspose.columns.0.y, inverseTranspose.columns.0.z),
            SIMD3<Float>(inverseTranspose.columns.1.x, inverseTranspose.columns.1.y, inverseTranspose.columns.1.z),
            SIMD3<Float>(inverseTranspose.columns.2.x, inverseTranspose.columns.2.y, inverseTranspose.columns.2.z)
        )
        
        return normalMatrix
    }
    
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}
}

#Preview {
    MetalView()
}
