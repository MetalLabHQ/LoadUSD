//
//  float4x4+Extensions.swift .swift
//  LoadUSD
//
//  Created by GH on 2/13/26.
//

extension float4x4 {
    init(translation t: SIMD3<Float>) {
        self = float4x4(
            SIMD4<Float>(1, 0, 0, 0),
            SIMD4<Float>(0, 1, 0, 0),
            SIMD4<Float>(0, 0, 1, 0),
            SIMD4<Float>(t.x, t.y, t.z, 1)
        )
    }
    
    init(scaling s: SIMD3<Float>) {
        self = float4x4(
            SIMD4<Float>(s.x, 0, 0, 0),
            SIMD4<Float>(0, s.y, 0, 0),
            SIMD4<Float>(0, 0, s.z, 0),
            SIMD4<Float>(0, 0, 0, 1)
        )
    }
    
    init(rotation r: SIMD3<Float>) {
        let rotationX = float4x4(
            SIMD4<Float>(1, 0, 0, 0),
            SIMD4<Float>(0, cos(r.x), sin(r.x), 0),
            SIMD4<Float>(0, -sin(r.x), cos(r.x), 0),
            SIMD4<Float>(0, 0, 0, 1)
        )
        
        let rotationY = float4x4(
            SIMD4<Float>(cos(r.y), 0, -sin(r.y), 0),
            SIMD4<Float>(0, 1, 0, 0),
            SIMD4<Float>(sin(r.y), 0, cos(r.y), 0),
            SIMD4<Float>(0, 0, 0, 1)
        )
        
        let rotationZ = float4x4(
            SIMD4<Float>(cos(r.z), sin(r.z), 0, 0),
            SIMD4<Float>(-sin(r.z), cos(r.z), 0, 0),
            SIMD4<Float>(0, 0, 1, 0),
            SIMD4<Float>(0, 0, 0, 1)
        )
        
        self = rotationZ * rotationY * rotationX
    }

    init(rotationX angle: Float) {
        self = float4x4(
            SIMD4<Float>(1, 0, 0, 0),
            SIMD4<Float>(0, cos(angle), sin(angle), 0),
            SIMD4<Float>(0, -sin(angle), cos(angle), 0),
            SIMD4<Float>(0, 0, 0, 1)
        )
    }
    
    init(rotationY angle: Float) {
        self = float4x4(
            SIMD4<Float>(cos(angle), 0, -sin(angle), 0),
            SIMD4<Float>(0, 1, 0, 0),
            SIMD4<Float>(sin(angle), 0, cos(angle), 0),
            SIMD4<Float>(0, 0, 0, 1)
        )
    }
    
    init(rotationZ angle: Float) {
        self = float4x4(
            SIMD4<Float>(cos(angle), sin(angle), 0, 0),
            SIMD4<Float>(-sin(angle), cos(angle), 0, 0),
            SIMD4<Float>(0, 0, 1, 0),
            SIMD4<Float>(0, 0, 0, 1)
        )
    }
}
