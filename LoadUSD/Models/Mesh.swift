//
//  Mesh.swift
//  LoadUSD
//
//  Created by GH on 1/5/26.
//

import MetalKit

struct Mesh {
    let vertexBuffers: [MTLBuffer]
    let vertexBufferOffsets: [Int]
    let submeshes: [Submesh]
    let transform: float4x4
    
    init(mtkMesh: MTKMesh, transform: float4x4) {
        self.transform = transform
        vertexBuffers = mtkMesh.vertexBuffers.map { $0.buffer }
        vertexBufferOffsets = mtkMesh.vertexBuffers.map { $0.offset }
        
        submeshes = mtkMesh.submeshes.map { mtkSubmesh in
            Submesh(
                indexCount: mtkSubmesh.indexCount,
                indexType: mtkSubmesh.indexType,
                indexBuffer: mtkSubmesh.indexBuffer.buffer,
                indexBufferOffset: mtkSubmesh.indexBuffer.offset
            )
        }
    }
}

struct Submesh {
    let indexCount: Int
    let indexType: MTLIndexType
    let indexBuffer: MTLBuffer
    let indexBufferOffset: Int
}
