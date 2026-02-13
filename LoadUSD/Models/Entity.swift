//
//  Entity.swift
//  LoadUSD
//
//  Created by GH on 1/5/26.
//

import MetalKit

class Entity: Transformable {
    var name: String = "Untitled"
    var meshes: [Mesh]
    var transform: Transform = Transform()
    
    init(object: MDLObject, device: MTLDevice) {
        self.name = object.name
        let meshInfos = Self.flattenMeshes(object)
        
        let meshes: [Mesh] = meshInfos.compactMap { meshInfo in
            let mdlMesh = meshInfo.mesh
            let meshTransform = meshInfo.transform
            
            if mdlMesh.vertexDescriptor.attributeNamed(MDLVertexAttributeNormal) == nil {
                mdlMesh.addNormals(withAttributeNamed: MDLVertexAttributeNormal, creaseThreshold: 0.0)
            }
            
            guard let mtkMesh = try? MTKMesh(mesh: mdlMesh, device: device) else { return nil }
            
            return Mesh(mtkMesh: mtkMesh, transform: meshTransform)
        }
        
        self.meshes = meshes
    }
    
    static func flattenMeshes(
        _ object: MDLObject,
        parentTransform: float4x4 = matrix_identity_float4x4
    ) -> [(mesh: MDLMesh, transform: float4x4)] {
        var meshes: [(mesh: MDLMesh, transform: float4x4)] = []
        let localTransform = object.transform?.matrix ?? matrix_identity_float4x4
        let worldTransform = parentTransform * localTransform
        
        if let mesh = object as? MDLMesh {
            meshes.append((mesh: mesh, transform: worldTransform))
        }
        
        for child in object.children.objects {
            meshes.append(contentsOf: flattenMeshes(child, parentTransform: worldTransform))
        }
        
        return meshes
    }
}
