//
//  VertexLayouts.swift
//  LoadUSD
//
//  Created by GH on 2/13/26.
//

import MetalKit

extension MTLVertexDescriptor {
    static var `defaultLayout`: MTLVertexDescriptor {
        let mtlVertexDescriptor = MTLVertexDescriptor()

        var offset = 0
        mtlVertexDescriptor.attributes[0].format = .float3
        mtlVertexDescriptor.attributes[0].offset = offset
        mtlVertexDescriptor.attributes[0].bufferIndex = 0
        offset += MemoryLayout<SIMD3<Float>>.stride

        mtlVertexDescriptor.attributes[1].format = .float3
        mtlVertexDescriptor.attributes[1].offset = offset
        mtlVertexDescriptor.attributes[1].bufferIndex = 0
        offset += MemoryLayout<SIMD3<Float>>.stride
        
        mtlVertexDescriptor.layouts[0].stride = offset

        return mtlVertexDescriptor
    }
}

extension MDLVertexDescriptor {
    static var `defaultLayout`: MDLVertexDescriptor {
        let mdlVertexDescriptor = MTKModelIOVertexDescriptorFromMetal(.defaultLayout)
        
        (mdlVertexDescriptor.attributes[0] as? MDLVertexAttribute)?.name = MDLVertexAttributePosition
        (mdlVertexDescriptor.attributes[1] as? MDLVertexAttribute)?.name = MDLVertexAttributeNormal

        return mdlVertexDescriptor
    }
}
