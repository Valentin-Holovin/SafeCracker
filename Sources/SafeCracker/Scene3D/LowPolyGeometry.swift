#if os(macOS)
import AppKit
#else
import UIKit
#endif
import CoreText
import Foundation
import SceneKit

enum LowPolyGeometry {
    struct Triangle {
        let a: SCNVector3
        let b: SCNVector3
        let c: SCNVector3
    }

    // MARK: - Core Flat-Shaded Mesh Builder

    static func buildFlatMesh(
        triangles: [Triangle],
        color: PlatformColor,
        metalness: CGFloat = 0.45,
        roughness: CGFloat = 0.38,
        emission: PlatformColor? = nil
    ) -> SCNGeometry {
        var vertices: [SCNVector3] = []
        var normals: [SCNVector3] = []
        var indices: [UInt32] = []

        vertices.reserveCapacity(triangles.count * 3)
        normals.reserveCapacity(triangles.count * 3)
        indices.reserveCapacity(triangles.count * 3)

        for tri in triangles {
            let ab = SCNVector3(tri.b.x - tri.a.x, tri.b.y - tri.a.y, tri.b.z - tri.a.z)
            let ac = SCNVector3(tri.c.x - tri.a.x, tri.c.y - tri.a.y, tri.c.z - tri.a.z)
            let n = normalize(cross(ab, ac))

            let base = UInt32(vertices.count)
            vertices.append(tri.a)
            vertices.append(tri.b)
            vertices.append(tri.c)
            normals.append(n)
            normals.append(n)
            normals.append(n)
            indices.append(base)
            indices.append(base + 1)
            indices.append(base + 2)
        }

        let vertexSource = SCNGeometrySource(vertices: vertices)
        let normalSource = SCNGeometrySource(normals: normals)
        let element = SCNGeometryElement(indices: indices, primitiveType: .triangles)

        let geometry = SCNGeometry(sources: [vertexSource, normalSource], elements: [element])
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.diffuse.contents = color
        mat.metalness.contents = metalness
        mat.roughness.contents = roughness
        if let emission {
            mat.emission.contents = emission
        }
        mat.isDoubleSided = false
        geometry.materials = [mat]
        return geometry
    }

    private static func addQuad(_ tris: inout [Triangle], _ p0: SCNVector3, _ p1: SCNVector3, _ p2: SCNVector3, _ p3: SCNVector3) {
        tris.append(Triangle(a: p0, b: p1, c: p2))
        tris.append(Triangle(a: p0, b: p2, c: p3))
    }

    private static func cross(_ u: SCNVector3, _ v: SCNVector3) -> SCNVector3 {
        SCNVector3(
            u.y * v.z - u.z * v.y,
            u.z * v.x - u.x * v.z,
            u.x * v.y - u.y * v.x
        )
    }

    private static func normalize(_ v: SCNVector3) -> SCNVector3 {
        let len = sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
        guard len > 0.00001 else { return SCNVector3(0, 0, 1) }
        return SCNVector3(v.x / len, v.y / len, v.z / len)
    }

    // MARK: - Faceted Primitives

    /// Bevelled low-poly ring lying in XY plane, extruded along Z.
    static func facetedRing(
        innerRadius: CGFloat,
        outerRadius: CGFloat,
        depth: CGFloat,
        bevel: CGFloat = 0.08,
        segments: Int = 16,
        color: PlatformColor,
        metalness: CGFloat = 0.55,
        roughness: CGFloat = 0.34,
        emission: PlatformColor? = nil
    ) -> SCNGeometry {
        var tris: [Triangle] = []
        let halfD = depth * 0.5
        let b = min(bevel, (outerRadius - innerRadius) * 0.35, halfD * 0.6)

        // Profile around the cross-section (r, z) in CCW order
        let profile: [(CGFloat, CGFloat)] = [
            (innerRadius, -halfD),
            (outerRadius - b, -halfD),
            (outerRadius, -halfD + b),
            (outerRadius, halfD - b),
            (outerRadius - b, halfD),
            (innerRadius + b, halfD),
            (innerRadius, halfD - b)
        ]

        let pCount = profile.count
        for i in 0..<segments {
            let a0 = CGFloat(i) / CGFloat(segments) * .pi * 2
            let a1 = CGFloat(i + 1) / CGFloat(segments) * .pi * 2
            let c0 = cos(a0), s0 = sin(a0)
            let c1 = cos(a1), s1 = sin(a1)

            for j in 0..<pCount {
                let (r0, z0) = profile[j]
                let (r1, z1) = profile[(j + 1) % pCount]

                let v00 = SCNVector3(r0 * c0, r0 * s0, z0)
                let v01 = SCNVector3(r1 * c0, r1 * s0, z1)
                let v11 = SCNVector3(r1 * c1, r1 * s1, z1)
                let v10 = SCNVector3(r0 * c1, r0 * s1, z0)
                addQuad(&tris, v00, v10, v11, v01)
            }
        }

        return buildFlatMesh(triangles: tris, color: color, metalness: metalness, roughness: roughness, emission: emission)
    }

    /// Bevelled polygonal disc/cylinder in XY plane extruded along Z.
    static func facetedDisc(
        radius: CGFloat,
        depth: CGFloat,
        bevel: CGFloat = 0.08,
        segments: Int = 12,
        color: PlatformColor,
        metalness: CGFloat = 0.55,
        roughness: CGFloat = 0.35,
        emission: PlatformColor? = nil
    ) -> SCNGeometry {
        var tris: [Triangle] = []
        let halfD = depth * 0.5
        let b = min(bevel, radius * 0.35, halfD * 0.8)
        let frontCenter = SCNVector3(0, 0, halfD)
        let backCenter = SCNVector3(0, 0, -halfD)

        for i in 0..<segments {
            let a0 = CGFloat(i) / CGFloat(segments) * .pi * 2 + .pi / CGFloat(segments)
            let a1 = CGFloat(i + 1) / CGFloat(segments) * .pi * 2 + .pi / CGFloat(segments)
            let c0 = cos(a0), s0 = sin(a0)
            let c1 = cos(a1), s1 = sin(a1)

            let fInner0 = SCNVector3((radius - b) * c0, (radius - b) * s0, halfD)
            let fInner1 = SCNVector3((radius - b) * c1, (radius - b) * s1, halfD)
            let fOuter0 = SCNVector3(radius * c0, radius * s0, halfD - b)
            let fOuter1 = SCNVector3(radius * c1, radius * s1, halfD - b)
            let bOuter0 = SCNVector3(radius * c0, radius * s0, -halfD + b)
            let bOuter1 = SCNVector3(radius * c1, radius * s1, -halfD + b)
            let bInner0 = SCNVector3((radius - b) * c0, (radius - b) * s0, -halfD)
            let bInner1 = SCNVector3((radius - b) * c1, (radius - b) * s1, -halfD)

            // Front face
            tris.append(Triangle(a: frontCenter, b: fInner0, c: fInner1))
            // Front bevel
            addQuad(&tris, fInner0, fOuter0, fOuter1, fInner1)
            // Side wall
            addQuad(&tris, fOuter0, bOuter0, bOuter1, fOuter1)
            // Back bevel
            addQuad(&tris, bOuter0, bInner0, bInner1, bOuter1)
            // Back face
            tris.append(Triangle(a: backCenter, b: bInner1, c: bInner0))
        }

        return buildFlatMesh(triangles: tris, color: color, metalness: metalness, roughness: roughness, emission: emission)
    }

    /// Faceted low-poly triangular back wall with gentle geometric relief (catches warm vault light).
    static func facetedBackWall(
        radius: CGFloat,
        rings: Int = 3,
        sectors: Int = 12,
        color: PlatformColor
    ) -> SCNGeometry {
        var tris: [Triangle] = []
        // Deterministic pseudo-random Z relief so each facet has distinct angle
        func relief(_ rIdx: Int, _ sIdx: Int) -> CGFloat {
            let seed = sin(Double(rIdx * 37 + sIdx * 17)) * 43758.5453
            let frac = seed - floor(seed)
            return CGFloat((frac - 0.5) * 0.14)
        }

        var ringPts: [[SCNVector3]] = []
        for r in 1...rings {
            var pts: [SCNVector3] = []
            let rad = radius * CGFloat(r) / CGFloat(rings)
            for s in 0..<sectors {
                let angle = (CGFloat(s) + (r % 2 == 0 ? 0.5 : 0.0)) / CGFloat(sectors) * .pi * 2
                let z = (r == rings) ? 0.0 : relief(r, s)
                pts.append(SCNVector3(rad * cos(angle), rad * sin(angle), z))
            }
            ringPts.append(pts)
        }

        let center = SCNVector3(0, 0, 0.06)
        // Center fan
        for s in 0..<sectors {
            let p0 = ringPts[0][s]
            let p1 = ringPts[0][(s + 1) % sectors]
            tris.append(Triangle(a: center, b: p0, c: p1))
        }
        // Rings
        for r in 0..<(rings - 1) {
            for s in 0..<sectors {
                let next = (s + 1) % sectors
                let i0 = ringPts[r][s]
                let i1 = ringPts[r][next]
                let o0 = ringPts[r + 1][s]
                let o1 = ringPts[r + 1][next]
                addQuad(&tris, i0, o0, o1, i1)
            }
        }

        return buildFlatMesh(triangles: tris, color: color, metalness: 0.25, roughness: 0.62)
    }

    /// Low-poly faceted UV sphere (with optional axis scaling for ellipsoid/duck shapes).
    static func facetedEllipsoid(
        rx: CGFloat,
        ry: CGFloat,
        rz: CGFloat,
        rings: Int = 6,
        sectors: Int = 10,
        color: PlatformColor,
        metalness: CGFloat = 0.45,
        roughness: CGFloat = 0.32,
        emission: PlatformColor? = nil
    ) -> SCNGeometry {
        var tris: [Triangle] = []
        func pt(_ r: Int, _ s: Int) -> SCNVector3 {
            let phi = CGFloat(r) / CGFloat(rings) * .pi
            let theta = CGFloat(s) / CGFloat(sectors) * .pi * 2
            let x = rx * sin(phi) * cos(theta)
            let y = ry * cos(phi)
            let z = rz * sin(phi) * sin(theta)
            return SCNVector3(x, y, z)
        }

        for r in 0..<rings {
            for s in 0..<sectors {
                let p00 = pt(r, s)
                let p10 = pt(r + 1, s)
                let p11 = pt(r + 1, (s + 1) % sectors)
                let p01 = pt(r, (s + 1) % sectors)

                if r == 0 {
                    tris.append(Triangle(a: p00, b: p11, c: p10))
                } else if r == rings - 1 {
                    tris.append(Triangle(a: p00, b: p01, c: p10))
                } else {
                    addQuad(&tris, p00, p01, p11, p10)
                }
            }
        }

        return buildFlatMesh(triangles: tris, color: color, metalness: metalness, roughness: roughness, emission: emission)
    }

    /// Trapezoidal gold ingot bar.
    static func facetedIngot(
        width: CGFloat,
        height: CGFloat,
        depth: CGFloat,
        taper: CGFloat = 0.72,
        color: PlatformColor
    ) -> SCNGeometry {
        let bw = width * 0.5, bd = depth * 0.5
        let tw = bw * taper, td = bd * taper
        let h0 = -height * 0.5, h1 = height * 0.5

        let b0 = SCNVector3(-bw, h0, -bd)
        let b1 = SCNVector3( bw, h0, -bd)
        let b2 = SCNVector3( bw, h0,  bd)
        let b3 = SCNVector3(-bw, h0,  bd)

        let t0 = SCNVector3(-tw, h1, -td)
        let t1 = SCNVector3( tw, h1, -td)
        let t2 = SCNVector3( tw, h1,  td)
        let t3 = SCNVector3(-tw, h1,  td)

        var tris: [Triangle] = []
        // Top
        addQuad(&tris, t3, t2, t1, t0)
        // Bottom
        addQuad(&tris, b0, b1, b2, b3)
        // Sides
        addQuad(&tris, b3, b2, t2, t3) // Front
        addQuad(&tris, b2, b1, t1, t2) // Right
        addQuad(&tris, b1, b0, t0, t1) // Back
        addQuad(&tris, b0, b3, t3, t0) // Left

        return buildFlatMesh(triangles: tris, color: color, metalness: 0.72, roughness: 0.28)
    }

    /// Brilliant-cut low-poly diamond crystal.
    static func facetedDiamond(
        radius: CGFloat,
        topHeight: CGFloat,
        bottomHeight: CGFloat,
        segments: Int = 8,
        color: PlatformColor,
        emission: PlatformColor? = nil
    ) -> SCNGeometry {
        var tris: [Triangle] = []
        let tableR = radius * 0.58
        let topCenter = SCNVector3(0, topHeight, 0)
        let bottomTip = SCNVector3(0, -bottomHeight, 0)

        for i in 0..<segments {
            let a0 = CGFloat(i) / CGFloat(segments) * .pi * 2
            let a1 = CGFloat(i + 1) / CGFloat(segments) * .pi * 2

            let t0 = SCNVector3(tableR * cos(a0), topHeight, tableR * sin(a0))
            let t1 = SCNVector3(tableR * cos(a1), topHeight, tableR * sin(a1))
            let g0 = SCNVector3(radius * cos(a0), 0, radius * sin(a0))
            let g1 = SCNVector3(radius * cos(a1), 0, radius * sin(a1))

            // Table top
            tris.append(Triangle(a: topCenter, b: t1, c: t0))
            // Crown bevel
            addQuad(&tris, t0, t1, g1, g0)
            // Pavilion bottom
            tris.append(Triangle(a: g0, b: g1, c: bottomTip))
        }

        return buildFlatMesh(triangles: tris, color: color, metalness: 0.25, roughness: 0.12, emission: emission)
    }

    /// Faceted red-gold pointer triangle at 12 o'clock.
    static func facetedPointer(width: CGFloat = 0.28, height: CGFloat = 0.34, depth: CGFloat = 0.14) -> SCNGeometry {
        let hw = width * 0.5
        let peak = SCNVector3(0, 0.04, depth * 0.85)
        let topL = SCNVector3(-hw, height * 0.5, 0)
        let topR = SCNVector3(hw, height * 0.5, 0)
        let tip = SCNVector3(0, -height * 0.5, 0.02)
        let backTopL = SCNVector3(-hw, height * 0.5, -depth * 0.4)
        let backTopR = SCNVector3(hw, height * 0.5, -depth * 0.4)
        let backTip = SCNVector3(0, -height * 0.5, -depth * 0.4)

        var tris: [Triangle] = []
        // Front 3 faceted faces meeting at peak
        tris.append(Triangle(a: topL, b: tip, c: peak))
        tris.append(Triangle(a: tip, b: topR, c: peak))
        tris.append(Triangle(a: topR, b: topL, c: peak))
        // Sides
        addQuad(&tris, backTopL, backTip, tip, topL)
        addQuad(&tris, tip, backTip, backTopR, topR)
        addQuad(&tris, topR, backTopR, backTopL, topL)

        let coralRed = PlatformColor(red: 0.96, green: 0.29, blue: 0.28, alpha: 1.0)
        return buildFlatMesh(
            triangles: tris,
            color: coralRed,
            metalness: 0.35,
            roughness: 0.28,
            emission: PlatformColor(red: 0.35, green: 0.06, blue: 0.05, alpha: 1.0)
        )
    }

    /// Octahedral sparkle star for victory chamber.
    static func facetedSparkle(size: CGFloat = 0.09) -> SCNGeometry {
        let top = SCNVector3(0, size * 1.4, 0)
        let bot = SCNVector3(0, -size * 1.4, 0)
        let p0 = SCNVector3(size, 0, 0)
        let p1 = SCNVector3(0, 0, size)
        let p2 = SCNVector3(-size, 0, 0)
        let p3 = SCNVector3(0, 0, -size)

        var tris: [Triangle] = []
        tris.append(Triangle(a: top, b: p1, c: p0))
        tris.append(Triangle(a: top, b: p2, c: p1))
        tris.append(Triangle(a: top, b: p3, c: p2))
        tris.append(Triangle(a: top, b: p0, c: p3))
        tris.append(Triangle(a: bot, b: p0, c: p1))
        tris.append(Triangle(a: bot, b: p1, c: p2))
        tris.append(Triangle(a: bot, b: p2, c: p3))
        tris.append(Triangle(a: bot, b: p3, c: p0))

        let gold = PlatformColor(red: 1.0, green: 0.87, blue: 0.42, alpha: 1.0)
        return buildFlatMesh(
            triangles: tris,
            color: gold,
            metalness: 0.7,
            roughness: 0.15,
            emission: PlatformColor(red: 0.85, green: 0.62, blue: 0.15, alpha: 1.0)
        )
    }

    // MARK: - Realistic Architectural Safe Primitives (Beveled Cabinets, Hinges & 3-Spoke Handles)

    /// Crisp 45-degree chamfered low-poly box for realistic rectangular safe bodies, doors & hinges.
    static func beveledBox(
        width: CGFloat,
        height: CGFloat,
        depth: CGFloat,
        chamfer: CGFloat = 0.04,
        color: PlatformColor,
        metalness: CGFloat = 0.55,
        roughness: CGFloat = 0.36,
        emission: PlatformColor? = nil
    ) -> SCNGeometry {
        let box = SCNBox(width: width, height: height, length: depth, chamferRadius: chamfer)
        box.chamferSegmentCount = 1
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.diffuse.contents = color
        mat.metalness.contents = metalness
        mat.roughness.contents = roughness
        if let emission {
            mat.emission.contents = emission
        }
        box.materials = [mat]
        return box
    }

    /// Hollow rectangular safe cabinet (top, bottom, left, right, back walls) so the front opens cleanly
    /// to reveal the illuminated velvet treasure showcase inside!
    static func makeRectCabinet(
        width: CGFloat,
        height: CGFloat,
        depth: CGFloat,
        wall: CGFloat,
        outerColor: PlatformColor,
        innerColor: PlatformColor,
        metalness: CGFloat = 0.52,
        roughness: CGFloat = 0.40
    ) -> SCNNode {
        let cabinet = SCNNode()
        let halfW = width * 0.5
        let halfH = height * 0.5
        let zCenter = -depth * 0.5

        let horizGeo = beveledBox(width: width, height: wall, depth: depth, chamfer: 0.04, color: outerColor, metalness: metalness, roughness: roughness)
        let top = SCNNode(geometry: horizGeo)
        top.position = SCNVector3(0, halfH - wall * 0.5, zCenter)
        cabinet.addChildNode(top)

        let bottom = SCNNode(geometry: horizGeo)
        bottom.position = SCNVector3(0, -halfH + wall * 0.5, zCenter)
        cabinet.addChildNode(bottom)

        let sideGeo = beveledBox(width: wall, height: height - wall * 1.6, depth: depth, chamfer: 0.035, color: outerColor, metalness: metalness, roughness: roughness)
        let left = SCNNode(geometry: sideGeo)
        left.position = SCNVector3(-halfW + wall * 0.5, 0, zCenter)
        cabinet.addChildNode(left)

        let right = SCNNode(geometry: sideGeo)
        right.position = SCNVector3(halfW - wall * 0.5, 0, zCenter)
        cabinet.addChildNode(right)

        // Warm bronze-plum interior backplate so open-door treasure showcase pops cleanly without whiteout!
        let back = SCNNode(geometry: beveledBox(width: width - wall * 0.6, height: height - wall * 0.6, depth: 0.14, chamfer: 0.02, color: innerColor, metalness: 0.30, roughness: 0.58))
        back.position = SCNVector3(0, 0, -depth + 0.07)
        cabinet.addChildNode(back)

        return cabinet
    }

    /// Two realistic external barrel hinges (mounted along the left hinge axis of rectangular safes).
    static func addExternalHinges(
        to parent: SCNNode,
        sideX: CGFloat,
        topY: CGFloat,
        bottomY: CGFloat,
        zPos: CGFloat,
        armDir: CGFloat = 1.0,
        bodyColor: PlatformColor,
        pinColor: PlatformColor
    ) {
        let barrelGeo = facetedDisc(radius: 0.085, depth: 0.34, bevel: 0.02, segments: 8, color: bodyColor, metalness: 0.62, roughness: 0.34)
        let pinCapGeo = facetedDisc(radius: 0.062, depth: 0.40, bevel: 0.015, segments: 8, color: pinColor, metalness: 0.86, roughness: 0.20)
        let strapGeo = beveledBox(width: 0.34, height: 0.14, depth: 0.09, chamfer: 0.02, color: bodyColor, metalness: 0.60, roughness: 0.36)

        for y in [topY, bottomY] {
            let barrel = SCNNode(geometry: barrelGeo)
            barrel.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
            barrel.position = SCNVector3(sideX, y, zPos)
            parent.addChildNode(barrel)

            let pin = SCNNode(geometry: pinCapGeo)
            pin.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
            pin.position = SCNVector3(sideX, y, zPos)
            parent.addChildNode(pin)

            let strap = SCNNode(geometry: strapGeo)
            strap.position = SCNVector3(sideX + armDir * 0.16, y, zPos + 0.02)
            parent.addChildNode(strap)
        }
    }

    /// Realistic 3-spoke safe wheel handle (shared spoke/tip geometries for minimal GPU draw cost).
    static func makeThreeSpokeHandle(scale: CGFloat = 1.0, chromeColor: PlatformColor) -> SCNNode {
        let handle = SCNNode()
        let baseDisc = SCNNode(geometry: facetedDisc(radius: 0.18 * scale, depth: 0.08 * scale, bevel: 0.02 * scale, segments: 10, color: chromeColor, metalness: 0.88, roughness: 0.18))
        handle.addChildNode(baseDisc)

        let boss = SCNNode(geometry: facetedDisc(radius: 0.095 * scale, depth: 0.16 * scale, bevel: 0.025 * scale, segments: 8, color: chromeColor, metalness: 0.90, roughness: 0.16))
        boss.position = SCNVector3(0, 0, 0.08 * scale)
        handle.addChildNode(boss)

        let spokeGeo = facetedIngot(width: 0.36 * scale, height: 0.058 * scale, depth: 0.058 * scale, taper: 0.80, color: chromeColor)
        let tipGeo = facetedEllipsoid(rx: 0.042 * scale, ry: 0.042 * scale, rz: 0.042 * scale, rings: 4, sectors: 6, color: chromeColor, metalness: 0.92, roughness: 0.14)
        for i in 0..<3 {
            let a = CGFloat(i) / 3.0 * .pi * 2 + .pi / 2.0
            let sp = SCNNode(geometry: spokeGeo)
            sp.position = SCNVector3(cos(a) * 0.20 * scale, sin(a) * 0.20 * scale, 0.12 * scale)
            sp.eulerAngles = SCNVector3(0, 0, a)
            handle.addChildNode(sp)

            let tip = SCNNode(geometry: tipGeo)
            tip.position = SCNVector3(cos(a) * 0.38 * scale, sin(a) * 0.38 * scale, 0.12 * scale)
            handle.addChildNode(tip)
        }
        return handle
    }

    // MARK: - Detailed Gold Bullion, Coins & Bank Cash Helpers

    /// Detailed bank gold ingot with chamfered body + recessed top tray + gleaming raised mint bar.
    static func makeDetailedGoldIngot(scale: CGFloat = 1.0) -> SCNNode {
        let ingot = SCNNode()
        let richGold = PlatformColor(red: 0.99, green: 0.78, blue: 0.21, alpha: 1.0)
        let brightGold = PlatformColor(red: 1.0, green: 0.87, blue: 0.36, alpha: 1.0)
        let deepGold = PlatformColor(red: 0.84, green: 0.59, blue: 0.12, alpha: 1.0)

        let base = SCNNode(geometry: facetedIngot(width: 0.68 * scale, height: 0.175 * scale, depth: 0.34 * scale, taper: 0.72, color: richGold))
        ingot.addChildNode(base)

        let topPlate = SCNNode(geometry: facetedIngot(width: 0.45 * scale, height: 0.032 * scale, depth: 0.21 * scale, taper: 0.88, color: deepGold))
        topPlate.position = SCNVector3(0, 0.095 * scale, 0)
        ingot.addChildNode(topPlate)

        let stamp = SCNNode(geometry: facetedIngot(width: 0.25 * scale, height: 0.026 * scale, depth: 0.105 * scale, taper: 0.78, color: brightGold))
        stamp.position = SCNVector3(0, 0.114 * scale, 0)
        ingot.addChildNode(stamp)

        return ingot
    }

    /// Detailed bank silver/platinum ingot with dark steel recess so facets read sharply under vault light.
    static func makeDetailedSilverIngot(scale: CGFloat = 1.0) -> SCNNode {
        let ingot = SCNNode()
        let brightSilver = PlatformColor(red: 0.72, green: 0.78, blue: 0.88, alpha: 1.0)
        let pureSilver = PlatformColor(red: 0.44, green: 0.50, blue: 0.62, alpha: 1.0)
        let deepSteel = PlatformColor(red: 0.24, green: 0.29, blue: 0.38, alpha: 1.0)

        let base = SCNNode(geometry: facetedIngot(width: 0.68 * scale, height: 0.175 * scale, depth: 0.34 * scale, taper: 0.72, color: pureSilver))
        ingot.addChildNode(base)

        let topPlate = SCNNode(geometry: facetedIngot(width: 0.45 * scale, height: 0.032 * scale, depth: 0.21 * scale, taper: 0.88, color: deepSteel))
        topPlate.position = SCNVector3(0, 0.095 * scale, 0)
        ingot.addChildNode(topPlate)

        let stamp = SCNNode(geometry: facetedIngot(width: 0.25 * scale, height: 0.026 * scale, depth: 0.105 * scale, taper: 0.78, color: brightSilver))
        stamp.position = SCNVector3(0, 0.114 * scale, 0)
        ingot.addChildNode(stamp)

        return ingot
    }

    /// Low-poly bank cash bundle wrapped in a crisp golden bank band.
    static func makeCashBundle(scale: CGFloat = 1.0) -> SCNNode {
        let bundle = SCNNode()
        let billGreen = PlatformColor(red: 0.20, green: 0.64, blue: 0.36, alpha: 1.0)
        let billEdge = PlatformColor(red: 0.76, green: 0.86, blue: 0.72, alpha: 1.0)
        let bandGold = PlatformColor(red: 0.98, green: 0.77, blue: 0.22, alpha: 1.0)

        // Inner bill edge block
        let core = SCNNode(geometry: facetedIngot(width: 0.56 * scale, height: 0.11 * scale, depth: 0.28 * scale, taper: 0.98, color: billEdge))
        bundle.addChildNode(core)

        // Top & bottom printed green bill covers
        let topBill = SCNNode(geometry: facetedIngot(width: 0.565 * scale, height: 0.022 * scale, depth: 0.285 * scale, taper: 0.98, color: billGreen))
        topBill.position = SCNVector3(0, 0.056 * scale, 0)
        bundle.addChildNode(topBill)

        let botBill = SCNNode(geometry: facetedIngot(width: 0.565 * scale, height: 0.022 * scale, depth: 0.285 * scale, taper: 0.98, color: billGreen))
        botBill.position = SCNVector3(0, -0.056 * scale, 0)
        bundle.addChildNode(botBill)

        // Center golden currency strap
        let strap = SCNNode(geometry: facetedIngot(width: 0.14 * scale, height: 0.145 * scale, depth: 0.30 * scale, taper: 0.99, color: bandGold))
        bundle.addChildNode(strap)

        return bundle
    }

    /// Clean flat-stacked low-poly faceted 24K gold coin stack.
    static func makeGoldCoinStack(count: Int, radius: CGFloat = 0.085, thickness: CGFloat = 0.034) -> SCNNode {
        let stack = SCNNode()
        let coinGold = PlatformColor(red: 1.0, green: 0.83, blue: 0.28, alpha: 1.0)
        let coinRim = PlatformColor(red: 0.88, green: 0.62, blue: 0.14, alpha: 1.0)
        let brightGeo = facetedDisc(
            radius: radius,
            depth: thickness,
            bevel: thickness * 0.22,
            segments: 10,
            color: coinGold,
            metalness: 0.88,
            roughness: 0.18
        )
        let warmGeo = facetedDisc(
            radius: radius,
            depth: thickness,
            bevel: thickness * 0.22,
            segments: 10,
            color: coinRim,
            metalness: 0.88,
            roughness: 0.20
        )
        for i in 0..<count {
            let coin = SCNNode(geometry: i % 2 == 0 ? brightGeo : warmGeo)
            // Keep coins strictly horizontal (rotate X only; no Z tilt that puts coins on edge!)
            coin.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
            let jitterX = CGFloat((i % 3) - 1) * 0.007
            let jitterZ = CGFloat(((i + 1) % 3) - 1) * 0.006
            coin.position = SCNVector3(jitterX, CGFloat(i) * (thickness + 0.003), jitterZ)
            stack.addChildNode(coin)
        }
        return stack
    }

    /// Single leaning coin for organic treasure pile detail.
    static func makeLeaningCoin(radius: CGFloat = 0.082) -> SCNNode {
        let coinGold = PlatformColor(red: 1.0, green: 0.84, blue: 0.30, alpha: 1.0)
        let coin = SCNNode(
            geometry: facetedDisc(
                radius: radius,
                depth: 0.028,
                bevel: 0.007,
                segments: 8,
                color: coinGold,
                metalness: 0.90,
                roughness: 0.18
            )
        )
        return coin
    }

    /// Tiny royal low-poly crown with ruby centerpiece.
    static func makeMiniCrown(scale: CGFloat = 1.0) -> SCNNode {
        let crown = SCNNode()
        let gold = PlatformColor(red: 1.0, green: 0.82, blue: 0.24, alpha: 1.0)
        let ruby = PlatformColor(red: 0.96, green: 0.18, blue: 0.28, alpha: 1.0)
        let rubyEmit = PlatformColor(red: 0.35, green: 0.03, blue: 0.06, alpha: 1.0)

        let band = SCNNode(geometry: facetedRing(innerRadius: 0.095 * scale, outerRadius: 0.135 * scale, depth: 0.07 * scale, bevel: 0.014 * scale, segments: 8, color: gold, metalness: 0.90, roughness: 0.18))
        band.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
        crown.addChildNode(band)

        for i in 0..<5 {
            let a = CGFloat(i) / 5.0 * .pi * 2
            let spike = SCNNode(geometry: facetedDiamond(radius: 0.035 * scale, topHeight: 0.01 * scale, bottomHeight: 0.095 * scale, segments: 4, color: gold))
            spike.eulerAngles = SCNVector3(0, 0, CGFloat.pi)
            spike.position = SCNVector3(cos(a) * 0.11 * scale, 0.075 * scale, sin(a) * 0.11 * scale)
            crown.addChildNode(spike)
        }

        let gem = SCNNode(geometry: facetedDiamond(radius: 0.032 * scale, topHeight: 0.016 * scale, bottomHeight: 0.025 * scale, segments: 6, color: ruby, emission: rubyEmit))
        gem.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
        gem.position = SCNVector3(0.132 * scale, 0.005 * scale, 0)
        crown.addChildNode(gem)

        return crown
    }

    // MARK: - Complete Low-Poly Showpiece Loot Dioramas (4 Regular + 5 Rare)

    static func makeLootNode(for item: LootItem) -> SCNNode {
        switch item {
        case .cashStacks: return makeCashStacksNode()
        case .coinHoard: return makeCoinHoardNode()
        case .silverGoldBars: return makeSilverGoldBarsNode()
        case .gemsAndKey: return makeGemsAndKeyNode()
        case .goldenDuck: return makeGoldenDuckNode()
        case .obsidianCat: return makeObsidianCatNode()
        case .emeraldDiamond: return makeEmeraldDiamondNode()
        case .goldIngots: return makeGoldIngotsNode()
        case .grandMasterCrown: return makeGrandMasterCrownNode()
        }
    }

    // MARK: - 4 Regular Vault Rewards

    private static func makeCashStacksNode() -> SCNNode {
        let root = SCNNode()

        let row1: [(SCNVector3, CGFloat)] = [
            (SCNVector3(-0.36, -0.42,  0.04),  0.14),
            (SCNVector3( 0.02, -0.42,  0.10), -0.05),
            (SCNVector3( 0.38, -0.42, -0.02), -0.18)
        ]
        for (pos, ry) in row1 {
            let b = makeCashBundle(scale: 1.04)
            b.position = pos
            b.eulerAngles = SCNVector3(0, ry + CGFloat.pi / 2, 0)
            root.addChildNode(b)
        }

        let b4 = makeCashBundle(scale: 1.02)
        b4.position = SCNVector3(-0.14, -0.28, 0.02)
        b4.eulerAngles = SCNVector3(0, 0.18, 0)
        root.addChildNode(b4)

        let b5 = makeCashBundle(scale: 1.02)
        b5.position = SCNVector3(0.18, -0.28, 0.04)
        b5.eulerAngles = SCNVector3(0, -0.22, 0)
        root.addChildNode(b5)

        let bTop = makeCashBundle(scale: 1.04)
        bTop.position = SCNVector3(0.0, -0.14, 0.03)
        bTop.eulerAngles = SCNVector3(0.04, 0.38, 0.03)
        root.addChildNode(bTop)

        let c1 = makeGoldCoinStack(count: 4, radius: 0.088, thickness: 0.036)
        c1.position = SCNVector3(-0.34, -0.47, 0.40)
        root.addChildNode(c1)

        let c2 = makeLeaningCoin(radius: 0.088)
        c2.position = SCNVector3(0.32, -0.42, 0.42)
        c2.eulerAngles = SCNVector3(-0.35, 0.25, 0.12)
        root.addChildNode(c2)

        root.scale = SCNVector3(1.10, 1.10, 1.10)
        root.position = SCNVector3(0, 0.04, 0)
        root.eulerAngles = SCNVector3(0.14, -0.22, 0)
        return root
    }

    private static func makeCoinHoardNode() -> SCNNode {
        let root = SCNNode()

        let towers: [(SCNVector3, Int, CGFloat)] = [
            (SCNVector3(-0.46, -0.47,  0.04),  5, 0.120),
            (SCNVector3(-0.22, -0.47, -0.06),  8, 0.128),
            (SCNVector3( 0.04, -0.47, -0.02), 11, 0.132),
            (SCNVector3( 0.29, -0.47, -0.06),  7, 0.126),
            (SCNVector3( 0.49, -0.47,  0.08),  4, 0.118),
            (SCNVector3(-0.10, -0.47,  0.24),  6, 0.122),
            (SCNVector3( 0.20, -0.47,  0.22),  5, 0.120)
        ]

        for (pos, count, rad) in towers {
            let stack = makeGoldCoinStack(count: count, radius: rad, thickness: 0.046)
            stack.position = pos
            root.addChildNode(stack)
        }

        let lean1 = makeLeaningCoin(radius: 0.115)
        lean1.position = SCNVector3(-0.34, -0.39, 0.36)
        lean1.eulerAngles = SCNVector3(-0.38, 0.32, 0.12)
        root.addChildNode(lean1)

        let lean2 = makeLeaningCoin(radius: 0.112)
        lean2.position = SCNVector3(0.05, -0.39, 0.44)
        lean2.eulerAngles = SCNVector3(-0.34, -0.14, -0.08)
        root.addChildNode(lean2)

        let lean3 = makeLeaningCoin(radius: 0.108)
        lean3.position = SCNVector3(0.39, -0.40, 0.35)
        lean3.eulerAngles = SCNVector3(-0.40, -0.35, 0.10)
        root.addChildNode(lean3)

        root.eulerAngles = SCNVector3(0.14, -0.20, 0)
        return root
    }

    private static func makeSilverGoldBarsNode() -> SCNNode {
        let root = SCNNode()

        // 2 dark-platinum silver bars spaced cleanly so facets & stamps contrast boldly with gold!
        let silver1 = makeDetailedSilverIngot(scale: 1.04)
        silver1.position = SCNVector3(-0.31, -0.40, 0.12)
        silver1.eulerAngles = SCNVector3(0, 0.38, 0)
        root.addChildNode(silver1)

        let silver2 = makeDetailedSilverIngot(scale: 1.04)
        silver2.position = SCNVector3(0.31, -0.40, -0.06)
        silver2.eulerAngles = SCNVector3(0, -0.32, 0)
        root.addChildNode(silver2)

        let goldTop = makeDetailedGoldIngot(scale: 1.08)
        goldTop.position = SCNVector3(0.0, -0.21, 0.03)
        goldTop.eulerAngles = SCNVector3(0, 0.12, 0)
        root.addChildNode(goldTop)

        let cL = makeGoldCoinStack(count: 5, radius: 0.088, thickness: 0.038)
        cL.position = SCNVector3(-0.56, -0.47, 0.34)
        root.addChildNode(cL)

        let cR = makeGoldCoinStack(count: 4, radius: 0.086, thickness: 0.038)
        cR.position = SCNVector3(0.54, -0.47, 0.34)
        root.addChildNode(cR)

        root.scale = SCNVector3(1.06, 1.06, 1.06)
        root.position = SCNVector3(0, 0.02, 0)
        root.eulerAngles = SCNVector3(0.14, -0.18, 0)
        return root
    }

    private static func makeGemsAndKeyNode() -> SCNNode {
        let root = SCNNode()
        let keyGold = PlatformColor(red: 1.0, green: 0.81, blue: 0.24, alpha: 1.0)
        let keyDarkGold = PlatformColor(red: 0.86, green: 0.62, blue: 0.14, alpha: 1.0)
        let rubyCol = PlatformColor(red: 0.96, green: 0.18, blue: 0.30, alpha: 1.0)
        let rubyEmit = PlatformColor(red: 0.34, green: 0.03, blue: 0.08, alpha: 1.0)
        let sapphireCol = PlatformColor(red: 0.18, green: 0.56, blue: 0.99, alpha: 1.0)
        let sapphireEmit = PlatformColor(red: 0.04, green: 0.16, blue: 0.38, alpha: 1.0)
        let amethystCol = PlatformColor(red: 0.74, green: 0.34, blue: 0.98, alpha: 1.0)
        let amethystEmit = PlatformColor(red: 0.22, green: 0.06, blue: 0.34, alpha: 1.0)

        let keyNode = SCNNode()
        let bow = SCNNode(geometry: facetedRing(innerRadius: 0.12, outerRadius: 0.23, depth: 0.075, bevel: 0.02, segments: 8, color: keyGold, metalness: 0.88, roughness: 0.18))
        bow.position = SCNVector3(-0.34, 0, 0)
        keyNode.addChildNode(bow)

        let bowCenterGem = SCNNode(geometry: facetedDiamond(radius: 0.075, topHeight: 0.04, bottomHeight: 0.04, segments: 6, color: rubyCol, emission: rubyEmit))
        bowCenterGem.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
        bowCenterGem.position = SCNVector3(-0.34, 0, 0)
        keyNode.addChildNode(bowCenterGem)

        let collar = SCNNode(geometry: facetedDisc(radius: 0.075, depth: 0.08, bevel: 0.018, segments: 6, color: keyDarkGold, metalness: 0.86, roughness: 0.20))
        collar.eulerAngles = SCNVector3(0, CGFloat.pi / 2, 0)
        collar.position = SCNVector3(-0.10, 0, 0)
        keyNode.addChildNode(collar)

        let shaft = SCNNode(geometry: facetedIngot(width: 0.64, height: 0.075, depth: 0.075, taper: 0.92, color: keyGold))
        shaft.position = SCNVector3(0.22, 0, 0)
        keyNode.addChildNode(shaft)

        let tooth1 = SCNNode(geometry: facetedIngot(width: 0.085, height: 0.18, depth: 0.065, taper: 0.86, color: keyGold))
        tooth1.position = SCNVector3(0.46, -0.10, 0)
        keyNode.addChildNode(tooth1)

        let tooth2 = SCNNode(geometry: facetedIngot(width: 0.075, height: 0.13, depth: 0.065, taper: 0.86, color: keyGold))
        tooth2.position = SCNVector3(0.32, -0.075, 0)
        keyNode.addChildNode(tooth2)

        keyNode.position = SCNVector3(0.02, -0.16, -0.05)
        keyNode.eulerAngles = SCNVector3(-0.22, -0.18, 0.28)
        root.addChildNode(keyNode)

        let ruby = SCNNode(geometry: facetedDiamond(radius: 0.24, topHeight: 0.12, bottomHeight: 0.22, segments: 7, color: rubyCol, emission: rubyEmit))
        ruby.position = SCNVector3(-0.34, -0.29, 0.26)
        ruby.eulerAngles = SCNVector3(0.24, 0.3, -0.18)
        root.addChildNode(ruby)

        let sapphire = SCNNode(geometry: facetedDiamond(radius: 0.22, topHeight: 0.11, bottomHeight: 0.20, segments: 6, color: sapphireCol, emission: sapphireEmit))
        sapphire.position = SCNVector3(0.34, -0.30, 0.24)
        sapphire.eulerAngles = SCNVector3(0.18, -0.4, 0.22)
        root.addChildNode(sapphire)

        let amethyst = SCNNode(geometry: facetedDiamond(radius: 0.17, topHeight: 0.09, bottomHeight: 0.15, segments: 6, color: amethystCol, emission: amethystEmit))
        amethyst.position = SCNVector3(0.02, -0.35, 0.36)
        amethyst.eulerAngles = SCNVector3(-0.25, 0.2, 0.12)
        root.addChildNode(amethyst)

        let c = makeGoldCoinStack(count: 4, radius: 0.082, thickness: 0.036)
        c.position = SCNVector3(-0.56, -0.47, 0.08)
        root.addChildNode(c)

        root.scale = SCNVector3(1.06, 1.06, 1.06)
        root.position = SCNVector3(0, 0.02, 0)
        root.eulerAngles = SCNVector3(0.12, -0.16, 0)
        return root
    }

    // MARK: - 5 Rare Boss Vault Rewards (Levels 10, 20, 30, 40, 50)

    private static func makeGrandMasterCrownNode() -> SCNNode {
        let root = SCNNode()
        let gold = PlatformColor(red: 1.0, green: 0.81, blue: 0.22, alpha: 1.0)
        let brightGold = PlatformColor(red: 1.0, green: 0.90, blue: 0.44, alpha: 1.0)
        let emeraldVelvet = PlatformColor(red: 0.06, green: 0.38, blue: 0.25, alpha: 1.0)
        let emeraldGem = PlatformColor(red: 0.18, green: 0.96, blue: 0.64, alpha: 1.0)
        let emeraldEmit = PlatformColor(red: 0.05, green: 0.36, blue: 0.22, alpha: 1.0)
        let rubyGem = PlatformColor(red: 0.98, green: 0.18, blue: 0.30, alpha: 1.0)
        let rubyEmit = PlatformColor(red: 0.36, green: 0.04, blue: 0.08, alpha: 1.0)

        let crown = SCNNode()
        crown.position = SCNVector3(0.0, -0.26, 0.0)

        let lowerRim = SCNNode(geometry: facetedRing(innerRadius: 0.34, outerRadius: 0.45, depth: 0.07, bevel: 0.018, segments: 12, color: brightGold, metalness: 0.92, roughness: 0.16))
        lowerRim.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
        lowerRim.position = SCNVector3(0, -0.14, 0)
        crown.addChildNode(lowerRim)

        let mainBand = SCNNode(geometry: facetedRing(innerRadius: 0.33, outerRadius: 0.43, depth: 0.22, bevel: 0.025, segments: 12, color: gold, metalness: 0.90, roughness: 0.18))
        mainBand.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
        mainBand.position = SCNVector3(0, -0.02, 0)
        crown.addChildNode(mainBand)

        let dome = SCNNode(geometry: facetedEllipsoid(rx: 0.34, ry: 0.27, rz: 0.34, rings: 5, sectors: 10, color: emeraldVelvet, metalness: 0.15, roughness: 0.62))
        dome.position = SCNVector3(0, 0.08, 0)
        crown.addChildNode(dome)

        // Share spike, pearl, and gem geometries across all 8 crown points for minimal GPU overhead!
        let cardinalSpikeGeo = facetedDiamond(radius: 0.095, topHeight: 0.02, bottomHeight: 0.30, segments: 4, color: gold)
        let minorSpikeGeo = facetedDiamond(radius: 0.075, topHeight: 0.02, bottomHeight: 0.21, segments: 4, color: gold)
        let cardinalPearlGeo = facetedEllipsoid(rx: 0.045, ry: 0.045, rz: 0.045, rings: 4, sectors: 6, color: brightGold, metalness: 0.94, roughness: 0.14)
        let minorPearlGeo = facetedEllipsoid(rx: 0.035, ry: 0.035, rz: 0.035, rings: 4, sectors: 6, color: brightGold, metalness: 0.94, roughness: 0.14)
        let emeraldBandGeo = facetedDiamond(radius: 0.068, topHeight: 0.032, bottomHeight: 0.045, segments: 6, color: emeraldGem, emission: emeraldEmit)
        let rubyBandGeo = facetedDiamond(radius: 0.052, topHeight: 0.032, bottomHeight: 0.045, segments: 6, color: rubyGem, emission: rubyEmit)

        let spikeCount = 8
        for i in 0..<spikeCount {
            let a = CGFloat(i) / CGFloat(spikeCount) * .pi * 2
            let isCardinal = (i % 2 == 0)
            let spikeHeight: CGFloat = isCardinal ? 0.30 : 0.21

            let spike = SCNNode(geometry: isCardinal ? cardinalSpikeGeo : minorSpikeGeo)
            spike.eulerAngles = SCNVector3(0, -a, CGFloat.pi)
            spike.position = SCNVector3(cos(a) * 0.39, 0.09 + spikeHeight * 0.45, sin(a) * 0.39)
            crown.addChildNode(spike)

            let pearl = SCNNode(geometry: isCardinal ? cardinalPearlGeo : minorPearlGeo)
            pearl.position = SCNVector3(cos(a) * 0.395, 0.09 + spikeHeight * 0.95, sin(a) * 0.395)
            crown.addChildNode(pearl)

            let gem = SCNNode(geometry: isCardinal ? emeraldBandGeo : rubyBandGeo)
            gem.position = SCNVector3(cos(a) * 0.445, -0.02, sin(a) * 0.445)
            gem.eulerAngles = SCNVector3(0, -a, CGFloat.pi / 2)
            crown.addChildNode(gem)
        }

        // Levitating Grand Master emerald diamond + gently spinning golden halo ring!
        let topDiamond = SCNNode(geometry: facetedDiamond(radius: 0.18, topHeight: 0.11, bottomHeight: 0.22, segments: 8, color: emeraldGem, emission: emeraldEmit))
        topDiamond.position = SCNVector3(0, 0.56, 0)
        let gemHover = SCNAction.sequence([
            SCNAction.moveBy(x: 0, y: 0.05, z: 0, duration: 1.4),
            SCNAction.moveBy(x: 0, y: -0.05, z: 0, duration: 1.4)
        ])
        gemHover.timingMode = .easeInEaseOut
        topDiamond.runAction(.repeatForever(gemHover))
        topDiamond.runAction(.repeatForever(SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 6.0)))
        crown.addChildNode(topDiamond)

        let halo = SCNNode(geometry: facetedRing(innerRadius: 0.23, outerRadius: 0.265, depth: 0.025, bevel: 0.008, segments: 12, color: brightGold, metalness: 0.92, roughness: 0.15, emission: PlatformColor(red: 0.35, green: 0.24, blue: 0.04, alpha: 1.0)))
        halo.eulerAngles = SCNVector3(CGFloat.pi / 2 + 0.28, 0, 0.22)
        halo.position = SCNVector3(0, 0.56, 0)
        halo.runAction(.repeatForever(SCNAction.rotateBy(x: 0, y: -.pi * 2, z: 0, duration: 5.2)))
        crown.addChildNode(halo)

        crown.eulerAngles = SCNVector3(0.06, 0.18, 0)
        root.addChildNode(crown)

        let leftBar = makeDetailedGoldIngot(scale: 0.78)
        leftBar.position = SCNVector3(-0.54, -0.42, 0.22)
        leftBar.eulerAngles = SCNVector3(0, 0.58, 0)
        root.addChildNode(leftBar)

        let rightBar = makeDetailedGoldIngot(scale: 0.78)
        rightBar.position = SCNVector3(0.54, -0.42, 0.22)
        rightBar.eulerAngles = SCNVector3(0, -0.58, 0)
        root.addChildNode(rightBar)

        let c1 = makeGoldCoinStack(count: 4, radius: 0.080, thickness: 0.035)
        c1.position = SCNVector3(-0.24, -0.47, 0.44)
        root.addChildNode(c1)

        let c2 = makeGoldCoinStack(count: 5, radius: 0.080, thickness: 0.035)
        c2.position = SCNVector3(0.24, -0.47, 0.44)
        root.addChildNode(c2)

        root.scale = SCNVector3(1.08, 1.08, 1.08)
        root.position = SCNVector3(0, 0.03, 0)
        root.eulerAngles = SCNVector3(0.12, -0.18, 0)
        return root
    }

    private static func makeGoldenDuckNode() -> SCNNode {
        let root = SCNNode()
        let duckGold = PlatformColor(red: 1.0, green: 0.80, blue: 0.22, alpha: 1.0)
        let wingGold = PlatformColor(red: 0.92, green: 0.67, blue: 0.13, alpha: 1.0)
        let beakOrange = PlatformColor(red: 0.98, green: 0.45, blue: 0.14, alpha: 1.0)
        let beakDark = PlatformColor(red: 0.84, green: 0.33, blue: 0.09, alpha: 1.0)
        let eyeDark = PlatformColor(red: 0.06, green: 0.07, blue: 0.10, alpha: 1.0)
        let whiteGlint = PlatformColor(white: 0.99, alpha: 1.0)

        let duck = SCNNode()
        duck.position = SCNVector3(-0.24, -0.04, 0.06)

        // Sculpted low-poly body + chest
        let body = SCNNode(geometry: facetedEllipsoid(rx: 0.40, ry: 0.29, rz: 0.31, rings: 6, sectors: 10, color: duckGold, metalness: 0.78, roughness: 0.20))
        body.position = SCNVector3(0.0, -0.18, 0.0)
        duck.addChildNode(body)

        let chest = SCNNode(geometry: facetedEllipsoid(rx: 0.25, ry: 0.23, rz: 0.25, rings: 5, sectors: 8, color: duckGold, metalness: 0.78, roughness: 0.20))
        chest.position = SCNVector3(0.18, -0.07, 0.0)
        duck.addChildNode(chest)

        // Head + cheeky tilted Royal Crown!
        let head = SCNNode(geometry: facetedEllipsoid(rx: 0.24, ry: 0.23, rz: 0.22, rings: 5, sectors: 9, color: duckGold, metalness: 0.78, roughness: 0.20))
        head.position = SCNVector3(0.20, 0.16, 0.0)
        duck.addChildNode(head)

        let crown = makeMiniCrown(scale: 0.92)
        crown.position = SCNVector3(0.18, 0.39, 0.0)
        crown.eulerAngles = SCNVector3(0.06, 0.15, 0.14)
        duck.addChildNode(crown)

        // Two-part sculpted orange bill
        let upperBeak = SCNNode(geometry: facetedIngot(width: 0.22, height: 0.065, depth: 0.16, taper: 0.42, color: beakOrange))
        upperBeak.position = SCNVector3(0.43, 0.14, 0.0)
        upperBeak.eulerAngles = SCNVector3(0, 0, -0.08)
        duck.addChildNode(upperBeak)

        let lowerBeak = SCNNode(geometry: facetedIngot(width: 0.18, height: 0.045, depth: 0.13, taper: 0.48, color: beakDark))
        lowerBeak.position = SCNVector3(0.40, 0.095, 0.0)
        lowerBeak.eulerAngles = SCNVector3(0, 0, 0.14)
        duck.addChildNode(lowerBeak)

        // Sculpted tail feathers
        let tail = SCNNode(geometry: facetedIngot(width: 0.22, height: 0.18, depth: 0.15, taper: 0.26, color: wingGold))
        tail.position = SCNVector3(-0.37, -0.01, 0.0)
        tail.eulerAngles = SCNVector3(0, 0, 0.64)
        duck.addChildNode(tail)

        // Layered 2-tier low-poly wings
        for side: CGFloat in [-1, 1] {
            let wingOuter = SCNNode(geometry: facetedEllipsoid(rx: 0.25, ry: 0.13, rz: 0.085, rings: 4, sectors: 7, color: wingGold, metalness: 0.80, roughness: 0.20))
            wingOuter.position = SCNVector3(-0.04, -0.14, side * 0.29)
            wingOuter.eulerAngles = SCNVector3(0, side * 0.18, 0.16)
            duck.addChildNode(wingOuter)

            let wingFeather = SCNNode(geometry: facetedIngot(width: 0.20, height: 0.065, depth: 0.06, taper: 0.55, color: duckGold))
            wingFeather.position = SCNVector3(-0.14, -0.12, side * 0.34)
            wingFeather.eulerAngles = SCNVector3(0, side * 0.25, 0.24)
            duck.addChildNode(wingFeather)
        }

        // Glossy eyes with crisp white sparkle highlight
        for side: CGFloat in [-1, 1] {
            let eye = SCNNode(geometry: facetedEllipsoid(rx: 0.042, ry: 0.046, rz: 0.038, rings: 4, sectors: 6, color: eyeDark, metalness: 0.1, roughness: 0.06))
            eye.position = SCNVector3(0.32, 0.21, side * 0.17)
            duck.addChildNode(eye)

            let glint = SCNNode(geometry: facetedEllipsoid(rx: 0.015, ry: 0.015, rz: 0.015, rings: 3, sectors: 5, color: whiteGlint, metalness: 0.0, roughness: 0.1, emission: whiteGlint))
            glint.position = SCNVector3(0.346, 0.228, side * 0.19)
            duck.addChildNode(glint)
        }
        duck.eulerAngles = SCNVector3(0, -0.22, 0)
        root.addChildNode(duck)

        // Detailed Gold Ingot pyramid beside Royal Ducky
        let bar1 = makeDetailedGoldIngot(scale: 0.84)
        bar1.position = SCNVector3(0.35, -0.42, -0.09)
        bar1.eulerAngles = SCNVector3(0, 0.30, 0)
        root.addChildNode(bar1)

        let bar2 = makeDetailedGoldIngot(scale: 0.84)
        bar2.position = SCNVector3(0.41, -0.42, 0.21)
        bar2.eulerAngles = SCNVector3(0, 0.10, 0)
        root.addChildNode(bar2)

        let barTop = makeDetailedGoldIngot(scale: 0.82)
        barTop.position = SCNVector3(0.38, -0.27, 0.06)
        barTop.eulerAngles = SCNVector3(0, 0.20, 0)
        root.addChildNode(barTop)

        // Coin stacks + leaning coins for rich treasure pile silhouette
        let coins1 = makeGoldCoinStack(count: 4, radius: 0.076)
        coins1.position = SCNVector3(-0.02, -0.48, 0.40)
        root.addChildNode(coins1)

        let coins2 = makeGoldCoinStack(count: 2, radius: 0.072)
        coins2.position = SCNVector3(0.16, -0.48, 0.44)
        root.addChildNode(coins2)

        let leaning = makeLeaningCoin(radius: 0.078)
        leaning.position = SCNVector3(0.28, -0.42, 0.40)
        leaning.eulerAngles = SCNVector3(-0.35, 0.4, 0.12)
        root.addChildNode(leaning)

        root.eulerAngles = SCNVector3(0.10, -0.26, 0)
        return root
    }

    private static func makeGoldIngotsNode() -> SCNNode {
        let root = SCNNode()

        // 6-Bar Bank Bullion Pyramid (3 bottom + 2 middle + 1 gleaming crown bar)
        let row1: [(SCNVector3, CGFloat)] = [
            (SCNVector3(-0.38, -0.41,  0.04),  0.08),
            (SCNVector3( 0.00, -0.41,  0.06), -0.02),
            (SCNVector3( 0.38, -0.41,  0.02), -0.08)
        ]
        for (pos, ry) in row1 {
            let bar = makeDetailedGoldIngot(scale: 0.88)
            bar.position = pos
            bar.eulerAngles = SCNVector3(0, ry + CGFloat.pi / 2, 0)
            root.addChildNode(bar)
        }

        let row2: [(SCNVector3, CGFloat)] = [
            (SCNVector3(-0.19, -0.25,  0.02),  0.04),
            (SCNVector3( 0.19, -0.25,  0.02), -0.05)
        ]
        for (pos, ry) in row2 {
            let bar = makeDetailedGoldIngot(scale: 0.86)
            bar.position = pos
            bar.eulerAngles = SCNVector3(0, ry + CGFloat.pi / 2, 0)
            root.addChildNode(bar)
        }

        let topBar = makeDetailedGoldIngot(scale: 0.86)
        topBar.position = SCNVector3(0.0, -0.09, 0.00)
        topBar.eulerAngles = SCNVector3(0, 0.14 + CGFloat.pi / 2, 0)
        root.addChildNode(topBar)

        // Stacked crisp green bank cash bundles with golden straps flanking front!
        let cashL1 = makeCashBundle(scale: 0.82)
        cashL1.position = SCNVector3(-0.56, -0.44, 0.34)
        cashL1.eulerAngles = SCNVector3(0, 0.55, 0)
        root.addChildNode(cashL1)

        let cashL2 = makeCashBundle(scale: 0.82)
        cashL2.position = SCNVector3(-0.54, -0.32, 0.32)
        cashL2.eulerAngles = SCNVector3(0, 0.42, 0)
        root.addChildNode(cashL2)

        let cashR = makeCashBundle(scale: 0.80)
        cashR.position = SCNVector3(0.54, -0.44, 0.34)
        cashR.eulerAngles = SCNVector3(0, -0.48, 0)
        root.addChildNode(cashR)

        // Gleaming coin stacks front-center
        let coins1 = makeGoldCoinStack(count: 5, radius: 0.075)
        coins1.position = SCNVector3(-0.16, -0.48, 0.44)
        root.addChildNode(coins1)

        let coins2 = makeGoldCoinStack(count: 3, radius: 0.074)
        coins2.position = SCNVector3(0.18, -0.48, 0.45)
        root.addChildNode(coins2)

        let leanCoin = makeLeaningCoin(radius: 0.076)
        leanCoin.position = SCNVector3(0.02, -0.43, 0.48)
        leanCoin.eulerAngles = SCNVector3(-0.42, 0.2, 0.1)
        root.addChildNode(leanCoin)

        // Levitating faceted emerald gem gently spinning above the bullion crown
        let miniGem = SCNNode(
            geometry: facetedDiamond(
                radius: 0.15,
                topHeight: 0.08,
                bottomHeight: 0.18,
                segments: 6,
                color: PlatformColor(red: 0.18, green: 0.96, blue: 0.68, alpha: 1.0),
                emission: PlatformColor(red: 0.05, green: 0.32, blue: 0.22, alpha: 1.0)
            )
        )
        miniGem.position = SCNVector3(0, 0.26, 0.02)
        let gemSpin = SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 4.5)
        let gemBob = SCNAction.sequence([
            SCNAction.moveBy(x: 0, y: 0.05, z: 0, duration: 1.3),
            SCNAction.moveBy(x: 0, y: -0.05, z: 0, duration: 1.3)
        ])
        gemBob.timingMode = .easeInEaseOut
        miniGem.runAction(.repeatForever(gemSpin))
        miniGem.runAction(.repeatForever(gemBob))
        root.addChildNode(miniGem)

        root.eulerAngles = SCNVector3(0.14, -0.28, 0)
        return root
    }

    private static func makeEmeraldDiamondNode() -> SCNNode {
        let root = SCNNode()
        let emerald = PlatformColor(red: 0.16, green: 0.94, blue: 0.68, alpha: 1.0)
        let cyanShard = PlatformColor(red: 0.32, green: 0.96, blue: 0.86, alpha: 1.0)
        let emit = PlatformColor(red: 0.04, green: 0.30, blue: 0.20, alpha: 1.0)
        let crownGold = PlatformColor(red: 0.99, green: 0.78, blue: 0.22, alpha: 1.0)
        let rubyAccent = PlatformColor(red: 0.96, green: 0.20, blue: 0.32, alpha: 1.0)

        // Ornate 6-prong royal golden crown cradle
        let settingBase = SCNNode(
            geometry: facetedRing(
                innerRadius: 0.22,
                outerRadius: 0.38,
                depth: 0.13,
                bevel: 0.032,
                segments: 12,
                color: crownGold,
                metalness: 0.88,
                roughness: 0.18
            )
        )
        settingBase.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
        settingBase.position = SCNVector3(0, -0.41, 0)
        root.addChildNode(settingBase)

        for i in 0..<6 {
            let angle = CGFloat(i) / 6.0 * .pi * 2
            let prong = SCNNode(geometry: facetedIngot(width: 0.062, height: 0.36, depth: 0.062, taper: 0.55, color: crownGold))
            prong.position = SCNVector3(cos(angle) * 0.32, -0.21, sin(angle) * 0.32)
            prong.eulerAngles = SCNVector3(sin(angle) * 0.28, 0, -cos(angle) * 0.28)
            root.addChildNode(prong)

            if i % 2 == 0 {
                let stud = SCNNode(geometry: facetedDiamond(radius: 0.042, topHeight: 0.02, bottomHeight: 0.03, segments: 6, color: rubyAccent, emission: PlatformColor(red: 0.32, green: 0.04, blue: 0.08, alpha: 1.0)))
                stud.position = SCNVector3(cos(angle) * 0.38, -0.40, sin(angle) * 0.38)
                root.addChildNode(stud)
            }
        }

        // Main hero brilliant-cut crystal with slow levitation & spin
        let gem = SCNNode(geometry: facetedDiamond(radius: 0.48, topHeight: 0.25, bottomHeight: 0.50, segments: 8, color: emerald, emission: emit))
        gem.position = SCNVector3(0, 0.14, 0)
        let spin = SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 7.5)
        let hover = SCNAction.sequence([
            SCNAction.moveBy(x: 0, y: 0.055, z: 0, duration: 1.5),
            SCNAction.moveBy(x: 0, y: -0.055, z: 0, duration: 1.5)
        ])
        hover.timingMode = .easeInEaseOut
        gem.runAction(.repeatForever(spin))
        gem.runAction(.repeatForever(hover))
        root.addChildNode(gem)

        // Two orbiting mini crystal shards floating gracefully around the jewel!
        let orbitPivot = SCNNode()
        orbitPivot.position = SCNVector3(0, 0.16, 0)
        for idx in 0..<2 {
            let sign: CGFloat = idx == 0 ? 1 : -1
            let shard = SCNNode(geometry: facetedDiamond(radius: 0.095, topHeight: 0.08, bottomHeight: 0.14, segments: 5, color: cyanShard, emission: emit))
            shard.position = SCNVector3(sign * 0.64, sign * 0.12, 0.08)
            shard.eulerAngles = SCNVector3(0.25, 0, sign * 0.35)
            orbitPivot.addChildNode(shard)
        }
        orbitPivot.runAction(.repeatForever(SCNAction.rotateBy(x: 0, y: -.pi * 2, z: 0, duration: 6.2)))
        root.addChildNode(orbitPivot)

        // Flanked by two gleaming stamped gold ingots + coins
        let leftBar = makeDetailedGoldIngot(scale: 0.80)
        leftBar.position = SCNVector3(-0.52, -0.42, 0.24)
        leftBar.eulerAngles = SCNVector3(0, 0.52, 0)
        root.addChildNode(leftBar)

        let rightBar = makeDetailedGoldIngot(scale: 0.80)
        rightBar.position = SCNVector3(0.52, -0.42, 0.24)
        rightBar.eulerAngles = SCNVector3(0, -0.52, 0)
        root.addChildNode(rightBar)

        let coins = makeGoldCoinStack(count: 4, radius: 0.072)
        coins.position = SCNVector3(0.0, -0.48, 0.44)
        root.addChildNode(coins)

        root.eulerAngles = SCNVector3(0.12, -0.20, 0)
        return root
    }

    private static func makeObsidianCatNode() -> SCNNode {
        let root = SCNNode()
        let fur = PlatformColor(red: 0.22, green: 0.26, blue: 0.38, alpha: 1.0)
        let bellyFur = PlatformColor(red: 0.34, green: 0.40, blue: 0.54, alpha: 1.0)
        let innerEarPink = PlatformColor(red: 0.96, green: 0.56, blue: 0.64, alpha: 1.0)
        let goldCollar = PlatformColor(red: 0.99, green: 0.78, blue: 0.22, alpha: 1.0)
        let eyeGlow = PlatformColor(red: 0.22, green: 0.98, blue: 0.66, alpha: 1.0)
        let pupilDark = PlatformColor(red: 0.04, green: 0.06, blue: 0.09, alpha: 1.0)
        let whiskerCol = PlatformColor(white: 0.88, alpha: 1.0)

        let cat = SCNNode()
        cat.position = SCNVector3(-0.22, -0.01, 0.04)

        // Seated body + soft lighter chest patch
        let body = SCNNode(geometry: facetedEllipsoid(rx: 0.29, ry: 0.36, rz: 0.27, rings: 5, sectors: 8, color: fur, metalness: 0.34, roughness: 0.42))
        body.position = SCNVector3(0, -0.18, 0)
        cat.addChildNode(body)

        let chest = SCNNode(geometry: facetedEllipsoid(rx: 0.16, ry: 0.22, rz: 0.12, rings: 4, sectors: 7, color: bellyFur, metalness: 0.25, roughness: 0.46))
        chest.position = SCNVector3(0, -0.18, 0.20)
        cat.addChildNode(chest)

        // Left resting paw + raised Right Lucky Paw holding a gleaming gold coin!
        let leftPaw = SCNNode(geometry: facetedEllipsoid(rx: 0.085, ry: 0.065, rz: 0.11, rings: 4, sectors: 6, color: bellyFur, metalness: 0.25, roughness: 0.46))
        leftPaw.position = SCNVector3(-0.12, -0.45, 0.21)
        cat.addChildNode(leftPaw)

        let raisedPaw = SCNNode(geometry: facetedEllipsoid(rx: 0.075, ry: 0.11, rz: 0.08, rings: 4, sectors: 6, color: bellyFur, metalness: 0.25, roughness: 0.44))
        raisedPaw.position = SCNVector3(0.22, -0.04, 0.22)
        raisedPaw.eulerAngles = SCNVector3(-0.3, 0, -0.45)
        cat.addChildNode(raisedPaw)

        let luckyCoin = makeLeaningCoin(radius: 0.095)
        luckyCoin.position = SCNVector3(0.24, 0.04, 0.28)
        luckyCoin.eulerAngles = SCNVector3(0.15, -0.25, 0)
        cat.addChildNode(luckyCoin)

        // Golden collar + dangling bell
        let collar = SCNNode(geometry: facetedRing(innerRadius: 0.16, outerRadius: 0.22, depth: 0.065, bevel: 0.02, segments: 10, color: goldCollar, metalness: 0.88, roughness: 0.18))
        collar.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
        collar.position = SCNVector3(0, 0.12, 0.02)
        cat.addChildNode(collar)

        let bell = SCNNode(geometry: facetedEllipsoid(rx: 0.060, ry: 0.060, rz: 0.060, rings: 4, sectors: 7, color: goldCollar, metalness: 0.92, roughness: 0.16))
        bell.position = SCNVector3(0, 0.045, 0.23)
        cat.addChildNode(bell)

        // Head + cheek tufts + snout + tiny pink nose + geometric whiskers!
        let head = SCNNode(geometry: facetedEllipsoid(rx: 0.25, ry: 0.21, rz: 0.23, rings: 5, sectors: 9, color: fur, metalness: 0.34, roughness: 0.40))
        head.position = SCNVector3(0, 0.30, 0.05)
        cat.addChildNode(head)

        let snout = SCNNode(geometry: facetedEllipsoid(rx: 0.10, ry: 0.075, rz: 0.08, rings: 4, sectors: 7, color: bellyFur, metalness: 0.25, roughness: 0.46))
        snout.position = SCNVector3(0, 0.24, 0.24)
        cat.addChildNode(snout)

        let nose = SCNNode(geometry: facetedDiamond(radius: 0.036, topHeight: 0.01, bottomHeight: 0.04, segments: 4, color: innerEarPink))
        nose.position = SCNVector3(0, 0.265, 0.31)
        nose.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
        cat.addChildNode(nose)

        // Crisp low-poly whiskers (2 per cheek)
        for side: CGFloat in [-1, 1] {
            for row in [-1, 1] {
                let whisker = SCNNode(geometry: facetedIngot(width: 0.14, height: 0.014, depth: 0.014, taper: 0.85, color: whiskerCol))
                whisker.position = SCNVector3(side * 0.21, 0.245 + CGFloat(row) * 0.026, 0.22)
                whisker.eulerAngles = SCNVector3(0, side * -0.22, side * CGFloat(row) * 0.14)
                cat.addChildNode(whisker)
            }
        }

        // Pointy triangular ears + pink inner triangles
        for side: CGFloat in [-1, 1] {
            let ear = SCNNode(geometry: facetedDiamond(radius: 0.10, topHeight: 0.02, bottomHeight: 0.23, segments: 4, color: fur))
            ear.eulerAngles = SCNVector3(0, 0, side * -0.26 + CGFloat.pi)
            ear.position = SCNVector3(side * 0.16, 0.51, 0.04)
            cat.addChildNode(ear)

            let innerEar = SCNNode(geometry: facetedDiamond(radius: 0.056, topHeight: 0.01, bottomHeight: 0.135, segments: 4, color: innerEarPink))
            innerEar.eulerAngles = SCNVector3(0, 0, side * -0.26 + CGFloat.pi)
            innerEar.position = SCNVector3(side * 0.155, 0.49, 0.08)
            cat.addChildNode(innerEar)
        }

        // Glowing emerald eyes + vertical slit pupils
        for side: CGFloat in [-1, 1] {
            let eye = SCNNode(geometry: facetedEllipsoid(rx: 0.052, ry: 0.056, rz: 0.03, rings: 4, sectors: 7, color: eyeGlow, metalness: 0.1, roughness: 0.1, emission: eyeGlow))
            eye.position = SCNVector3(side * 0.10, 0.33, 0.25)
            cat.addChildNode(eye)

            let pupil = SCNNode(geometry: facetedEllipsoid(rx: 0.018, ry: 0.040, rz: 0.015, rings: 3, sectors: 6, color: pupilDark, metalness: 0.1, roughness: 0.1))
            pupil.position = SCNVector3(side * 0.10, 0.33, 0.278)
            cat.addChildNode(pupil)
        }

        // 3-segment curved low-poly tail
        let tail1 = SCNNode(geometry: facetedIngot(width: 0.095, height: 0.28, depth: 0.095, taper: 0.85, color: fur))
        tail1.position = SCNVector3(-0.30, -0.34, -0.06)
        tail1.eulerAngles = SCNVector3(0.2, 0, 0.72)
        cat.addChildNode(tail1)

        let tail2 = SCNNode(geometry: facetedIngot(width: 0.085, height: 0.28, depth: 0.085, taper: 0.82, color: fur))
        tail2.position = SCNVector3(-0.42, -0.10, -0.05)
        tail2.eulerAngles = SCNVector3(0.05, 0, 0.12)
        cat.addChildNode(tail2)

        let tailTip = SCNNode(geometry: facetedEllipsoid(rx: 0.056, ry: 0.082, rz: 0.056, rings: 4, sectors: 6, color: bellyFur, metalness: 0.25, roughness: 0.45))
        tailTip.position = SCNVector3(-0.40, 0.08, -0.03)
        tailTip.eulerAngles = SCNVector3(0, 0, -0.35)
        cat.addChildNode(tailTip)

        cat.eulerAngles = SCNVector3(0, 0.22, 0)
        root.addChildNode(cat)

        // Personal Gold Ingot Stack + Coins next to Lucky Cat!
        let goldBar1 = makeDetailedGoldIngot(scale: 0.85)
        goldBar1.position = SCNVector3(0.38, -0.42, 0.12)
        goldBar1.eulerAngles = SCNVector3(0, -0.30, 0)
        root.addChildNode(goldBar1)

        let goldBar2 = makeDetailedGoldIngot(scale: 0.82)
        goldBar2.position = SCNVector3(0.40, -0.27, 0.10)
        goldBar2.eulerAngles = SCNVector3(0, 0.18, 0)
        root.addChildNode(goldBar2)

        let coins = makeGoldCoinStack(count: 4, radius: 0.075)
        coins.position = SCNVector3(0.10, -0.48, 0.38)
        root.addChildNode(coins)

        root.eulerAngles = SCNVector3(0.08, -0.16, 0)
        return root
    }

    // MARK: - Procedural Studio Reflection Environment (100% Cross-Platform CoreGraphics!)

    static func makeStudioEnvironmentImage() -> CGImage? {
        let width = 512
        let height = 256
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }

        let size = CGSize(width: width, height: height)
        // Vertical studio light gradient: cool softbox ceiling -> dark horizon -> warm brass floor bounce
        let colors = [
            PlatformColor(red: 0.72, green: 0.80, blue: 0.96, alpha: 1.0).cgColor,
            PlatformColor(red: 0.20, green: 0.24, blue: 0.34, alpha: 1.0).cgColor,
            PlatformColor(red: 0.08, green: 0.10, blue: 0.15, alpha: 1.0).cgColor,
            PlatformColor(red: 0.52, green: 0.38, blue: 0.16, alpha: 1.0).cgColor,
            PlatformColor(red: 0.10, green: 0.11, blue: 0.15, alpha: 1.0).cgColor
        ] as CFArray
        let locs: [CGFloat] = [0.0, 0.28, 0.52, 0.76, 1.0]
        if let grad = CGGradient(colorsSpace: cs, colors: colors, locations: locs) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: 0, y: size.height),
                end: CGPoint(x: 0, y: 0),
                options: []
            )
        }

        // Crisp top-left & right studio softbox strips for metallic facet highlights
        ctx.setFillColor(PlatformColor(red: 0.95, green: 0.97, blue: 1.0, alpha: 0.65).cgColor)
        ctx.fill(CGRect(x: 56, y: 175, width: 140, height: 48))

        ctx.setFillColor(PlatformColor(red: 1.0, green: 0.82, blue: 0.46, alpha: 0.45).cgColor)
        ctx.fill(CGRect(x: 330, y: 95, width: 110, height: 34))

        return ctx.makeImage()
    }

    // MARK: - High-DPI Procedural Dial Face (100% Cross-Platform CoreGraphics + CoreText!)

    static func makeDialFaceImage(
        tickCount: Int = VaultConfig.tickCount,
        chapter: VaultChapter = .classicBank,
        style: DialStyle = .classic,
        hideNumbers: Bool = false
    ) -> CGImage? {
        let width = 1024
        let height = 1024
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }

        let size = CGSize(width: width, height: height)
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        let radius = size.width * 0.49

        ctx.clear(CGRect(origin: .zero, size: size))
        ctx.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: false)
        ctx.clip()

        let bgPalette: [CGColor]
        let ringColor: CGColor
        let majorTickCol: CGColor
        let mediumTickCol: CGColor
        let zeroColor: CGColor
        let labelColor: CGColor

        switch style {
        case .brass:
            bgPalette = [
                PlatformColor(red: 0.34, green: 0.23, blue: 0.09, alpha: 1.0).cgColor,
                PlatformColor(red: 0.21, green: 0.14, blue: 0.06, alpha: 1.0).cgColor,
                PlatformColor(red: 0.12, green: 0.08, blue: 0.03, alpha: 1.0).cgColor
            ]
            ringColor = PlatformColor(red: 1.0, green: 0.85, blue: 0.38, alpha: 0.96).cgColor
            majorTickCol = PlatformColor(red: 1.0, green: 0.88, blue: 0.48, alpha: 0.98).cgColor
            mediumTickCol = PlatformColor(red: 0.92, green: 0.72, blue: 0.30, alpha: 0.78).cgColor
            zeroColor = PlatformColor(red: 1.0, green: 0.95, blue: 0.68, alpha: 1.0).cgColor
            labelColor = PlatformColor(red: 1.0, green: 0.93, blue: 0.74, alpha: 0.96).cgColor

        case .cyberNeon:
            bgPalette = [
                PlatformColor(red: 0.06, green: 0.15, blue: 0.24, alpha: 1.0).cgColor,
                PlatformColor(red: 0.03, green: 0.08, blue: 0.15, alpha: 1.0).cgColor,
                PlatformColor(red: 0.02, green: 0.04, blue: 0.09, alpha: 1.0).cgColor
            ]
            ringColor = PlatformColor(red: 0.12, green: 0.98, blue: 0.88, alpha: 0.96).cgColor
            majorTickCol = PlatformColor(red: 0.22, green: 1.0, blue: 0.90, alpha: 1.0).cgColor
            mediumTickCol = PlatformColor(red: 0.24, green: 0.76, blue: 1.0, alpha: 0.78).cgColor
            zeroColor = PlatformColor(red: 0.32, green: 1.0, blue: 0.94, alpha: 1.0).cgColor
            labelColor = PlatformColor(red: 0.78, green: 0.99, blue: 1.0, alpha: 0.96).cgColor

        case .obsidianRuby:
            bgPalette = [
                PlatformColor(red: 0.14, green: 0.07, blue: 0.10, alpha: 1.0).cgColor,
                PlatformColor(red: 0.08, green: 0.04, blue: 0.06, alpha: 1.0).cgColor,
                PlatformColor(red: 0.04, green: 0.02, blue: 0.03, alpha: 1.0).cgColor
            ]
            ringColor = PlatformColor(red: 1.0, green: 0.24, blue: 0.34, alpha: 0.95).cgColor
            majorTickCol = PlatformColor(red: 1.0, green: 0.34, blue: 0.42, alpha: 0.98).cgColor
            mediumTickCol = PlatformColor(red: 0.86, green: 0.30, blue: 0.38, alpha: 0.68).cgColor
            zeroColor = PlatformColor(red: 1.0, green: 0.44, blue: 0.48, alpha: 1.0).cgColor
            labelColor = PlatformColor(red: 1.0, green: 0.88, blue: 0.90, alpha: 0.95).cgColor

        case .royalEmerald:
            bgPalette = [
                PlatformColor(red: 0.06, green: 0.24, blue: 0.17, alpha: 1.0).cgColor,
                PlatformColor(red: 0.04, green: 0.14, blue: 0.10, alpha: 1.0).cgColor,
                PlatformColor(red: 0.02, green: 0.08, blue: 0.06, alpha: 1.0).cgColor
            ]
            ringColor = PlatformColor(red: 1.0, green: 0.84, blue: 0.34, alpha: 0.96).cgColor
            majorTickCol = PlatformColor(red: 0.24, green: 0.98, blue: 0.64, alpha: 0.98).cgColor
            mediumTickCol = PlatformColor(red: 0.96, green: 0.80, blue: 0.34, alpha: 0.74).cgColor
            zeroColor = PlatformColor(red: 1.0, green: 0.88, blue: 0.42, alpha: 1.0).cgColor
            labelColor = PlatformColor(red: 0.98, green: 0.96, blue: 0.82, alpha: 0.96).cgColor

        case .classic:
            switch chapter {
            case .classicBank:
                bgPalette = [
                    PlatformColor(red: 0.19, green: 0.22, blue: 0.30, alpha: 1.0).cgColor,
                    PlatformColor(red: 0.12, green: 0.14, blue: 0.20, alpha: 1.0).cgColor,
                    PlatformColor(red: 0.08, green: 0.10, blue: 0.15, alpha: 1.0).cgColor
                ]
                ringColor = PlatformColor(red: 0.98, green: 0.77, blue: 0.28, alpha: 0.85).cgColor
                majorTickCol = PlatformColor(red: 0.99, green: 0.82, blue: 0.38, alpha: 0.98).cgColor
                mediumTickCol = PlatformColor(red: 0.94, green: 0.84, blue: 0.58, alpha: 0.72).cgColor
                zeroColor = PlatformColor(red: 1.0, green: 0.84, blue: 0.36, alpha: 1.0).cgColor
                labelColor = PlatformColor(white: 0.94, alpha: 0.94).cgColor
            case .obsidianStealth:
                bgPalette = [
                    PlatformColor(red: 0.12, green: 0.13, blue: 0.16, alpha: 1.0).cgColor,
                    PlatformColor(red: 0.07, green: 0.08, blue: 0.10, alpha: 1.0).cgColor,
                    PlatformColor(red: 0.04, green: 0.04, blue: 0.06, alpha: 1.0).cgColor
                ]
                ringColor = PlatformColor(red: 0.74, green: 0.80, blue: 0.90, alpha: 0.76).cgColor
                majorTickCol = PlatformColor(red: 0.84, green: 0.88, blue: 0.96, alpha: 0.94).cgColor
                mediumTickCol = PlatformColor(white: 0.65, alpha: 0.60).cgColor
                zeroColor = PlatformColor(red: 1.0, green: 0.42, blue: 0.38, alpha: 1.0).cgColor
                labelColor = PlatformColor(white: 0.88, alpha: 0.92).cgColor
            case .cyberVault:
                bgPalette = [
                    PlatformColor(red: 0.08, green: 0.16, blue: 0.22, alpha: 1.0).cgColor,
                    PlatformColor(red: 0.05, green: 0.09, blue: 0.14, alpha: 1.0).cgColor,
                    PlatformColor(red: 0.03, green: 0.05, blue: 0.09, alpha: 1.0).cgColor
                ]
                ringColor = PlatformColor(red: 0.16, green: 0.96, blue: 0.82, alpha: 0.90).cgColor
                majorTickCol = PlatformColor(red: 0.22, green: 0.98, blue: 0.86, alpha: 0.98).cgColor
                mediumTickCol = PlatformColor(red: 0.30, green: 0.78, blue: 0.95, alpha: 0.70).cgColor
                zeroColor = PlatformColor(red: 0.22, green: 0.98, blue: 0.86, alpha: 1.0).cgColor
                labelColor = PlatformColor(red: 0.84, green: 0.98, blue: 1.0, alpha: 0.94).cgColor
            case .royalTreasury:
                bgPalette = [
                    PlatformColor(red: 0.28, green: 0.10, blue: 0.14, alpha: 1.0).cgColor,
                    PlatformColor(red: 0.18, green: 0.06, blue: 0.09, alpha: 1.0).cgColor,
                    PlatformColor(red: 0.11, green: 0.04, blue: 0.06, alpha: 1.0).cgColor
                ]
                ringColor = PlatformColor(red: 1.0, green: 0.84, blue: 0.34, alpha: 0.94).cgColor
                majorTickCol = PlatformColor(red: 1.0, green: 0.86, blue: 0.38, alpha: 0.98).cgColor
                mediumTickCol = PlatformColor(red: 0.94, green: 0.74, blue: 0.34, alpha: 0.74).cgColor
                zeroColor = PlatformColor(red: 1.0, green: 0.90, blue: 0.45, alpha: 1.0).cgColor
                labelColor = PlatformColor(red: 1.0, green: 0.93, blue: 0.78, alpha: 0.95).cgColor
            case .grandMaster:
                bgPalette = [
                    PlatformColor(red: 0.07, green: 0.20, blue: 0.15, alpha: 1.0).cgColor,
                    PlatformColor(red: 0.04, green: 0.12, blue: 0.10, alpha: 1.0).cgColor,
                    PlatformColor(red: 0.02, green: 0.06, blue: 0.05, alpha: 1.0).cgColor
                ]
                ringColor = PlatformColor(red: 0.20, green: 0.96, blue: 0.60, alpha: 0.92).cgColor
                majorTickCol = PlatformColor(red: 0.99, green: 0.84, blue: 0.36, alpha: 0.98).cgColor
                mediumTickCol = PlatformColor(red: 0.26, green: 0.88, blue: 0.58, alpha: 0.74).cgColor
                zeroColor = PlatformColor(red: 0.22, green: 0.98, blue: 0.62, alpha: 1.0).cgColor
                labelColor = PlatformColor(red: 0.92, green: 1.0, blue: 0.94, alpha: 0.95).cgColor
            }
        }

        if let gradient = CGGradient(colorsSpace: cs, colors: bgPalette as CFArray, locations: [0.0, 0.72, 1.0]) {
            ctx.drawRadialGradient(gradient, startCenter: center, startRadius: 40, endCenter: center, endRadius: radius, options: [.drawsAfterEndLocation])
        }

        // Low-poly pie facet wedges for subtle geometric sheen
        let wedgeCount = 20
        for i in 0..<wedgeCount {
            let a0 = CGFloat(i) / CGFloat(wedgeCount) * .pi * 2
            let a1 = CGFloat(i + 1) / CGFloat(wedgeCount) * .pi * 2
            ctx.beginPath()
            ctx.move(to: center)
            ctx.addArc(center: center, radius: radius, startAngle: a0, endAngle: a1, clockwise: false)
            ctx.closePath()
            let shade: CGFloat = (i % 2 == 0) ? 0.045 : 0.0
            ctx.setFillColor(PlatformColor.white.withAlphaComponent(shade).cgColor)
            ctx.fillPath()
        }

        // Precision machined concentric track rings
        ctx.setStrokeColor(ringColor)
        ctx.setLineWidth(6)
        ctx.addArc(center: center, radius: radius * 0.935, startAngle: 0, endAngle: .pi * 2, clockwise: false)
        ctx.strokePath()

        ctx.setStrokeColor(PlatformColor(white: 1.0, alpha: 0.10).cgColor)
        ctx.setLineWidth(2.5)
        ctx.addArc(center: center, radius: radius * 0.765, startAngle: 0, endAngle: .pi * 2, clockwise: false)
        ctx.strokePath()

        ctx.setStrokeColor(ringColor.copy(alpha: 0.25) ?? ringColor)
        ctx.setLineWidth(2.5)
        ctx.addArc(center: center, radius: radius * 0.565, startAngle: 0, endAngle: .pi * 2, clockwise: false)
        ctx.strokePath()

        let dialFont = PlatformFont.monospacedSystemFont(ofSize: 40, weight: .heavy)

        // Classic 0..99 bank vault dial: major ticks + numbers every 10, medium ticks every 5, fine ticks every 1
        for i in 0..<tickCount {
            let angle = (.pi / 2.0) - (CGFloat(i) / CGFloat(tickCount) * .pi * 2.0)
            let isMajor = (i % VaultConfig.majorTickStep == 0)
            let isMedium = !isMajor && (i % VaultConfig.mediumTickStep == 0)
            let outerR = radius * 0.90
            let innerR: CGFloat
            let lineWidth: CGFloat
            let strokeColor: CGColor

            if isMajor {
                innerR = radius * 0.785
                lineWidth = 7.2
                strokeColor = (i == 0 && !hideNumbers)
                    ? PlatformColor(red: 1.0, green: 0.42, blue: 0.34, alpha: 1.0).cgColor
                    : majorTickCol
            } else if isMedium {
                innerR = radius * 0.82
                lineWidth = 4.2
                strokeColor = mediumTickCol
            } else {
                innerR = radius * 0.855
                lineWidth = 2.4
                strokeColor = PlatformColor(white: 0.86, alpha: 0.32).cgColor
            }

            let p0 = CGPoint(x: center.x + cos(angle) * innerR, y: center.y + sin(angle) * innerR)
            let p1 = CGPoint(x: center.x + cos(angle) * outerR, y: center.y + sin(angle) * outerR)

            ctx.beginPath()
            ctx.move(to: p0)
            ctx.addLine(to: p1)
            ctx.setLineCap(.round)
            ctx.setLineWidth(lineWidth)
            ctx.setStrokeColor(strokeColor)
            ctx.strokePath()

            if isMajor && !hideNumbers {
                let labelR = radius * 0.67
                let textPos = CGPoint(x: center.x + cos(angle) * labelR, y: center.y + sin(angle) * labelR)
                let attrs: [CFString: Any] = [
                    kCTFontAttributeName: dialFont,
                    kCTForegroundColorAttributeName: (i == 0 ? zeroColor : labelColor)
                ]
                let attrStr = CFAttributedStringCreate(nil, "\(i)" as CFString, attrs as CFDictionary)!
                let line = CTLineCreateWithAttributedString(attrStr)
                var ascent: CGFloat = 0
                var descent: CGFloat = 0
                var leading: CGFloat = 0
                let lineWidthPx = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))

                ctx.saveGState()
                ctx.translateBy(x: textPos.x, y: textPos.y)
                ctx.rotate(by: angle - .pi / 2.0)
                ctx.textMatrix = .identity
                ctx.textPosition = CGPoint(x: -lineWidthPx * 0.5, y: -(ascent - descent) * 0.5)
                CTLineDraw(line, ctx)
                ctx.restoreGState()
            }
        }

        return ctx.makeImage()
    }
}
