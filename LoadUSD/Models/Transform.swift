//
//  Transform.swift
//  LoadUSD
//
//  Created by GH on 2/13/26.
//

struct Transform {
    var position: SIMD3<Float> = .zero
    var rotation: SIMD3<Float> = .zero
    var scale: SIMD3<Float> = SIMD3<Float>(1, 1, 1)
    
    var modelMatrix: float4x4 {
        let translation = float4x4(translation: position)
        let rotation = float4x4(rotation: rotation)
        let scale = float4x4(scaling: scale)
        return translation * rotation * scale
    }
}

protocol Transformable {
    var transform: Transform { get set }
}

extension Transformable {
    var position: SIMD3<Float> {
        get { transform.position }
        set { transform.position = newValue }
    }
    
    var rotation: SIMD3<Float> {
        get { transform.rotation }
        set { transform.rotation = newValue }
    }
    
    var scale: SIMD3<Float> {
        get { transform.scale }
        set { transform.scale = newValue }
    }
}
