import AppKit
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
        color: NSColor,
        metalness: CGFloat = 0.45,
        roughness: CGFloat = 0.38,
        emission: NSColor? = nil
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
        color: NSColor,
        metalness: CGFloat = 0.55,
        roughness: CGFloat = 0.34,
        emission: NSColor? = nil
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
        color: NSColor,
        metalness: CGFloat = 0.55,
        roughness: CGFloat = 0.35,
        emission: NSColor? = nil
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
        color: NSColor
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
        color: NSColor,
        metalness: CGFloat = 0.45,
        roughness: CGFloat = 0.32,
        emission: NSColor? = nil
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
        color: NSColor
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

        return buildFlatMesh(triangles: tris, color: color, metalness: 0.85, roughness: 0.22)
    }

    /// Brilliant-cut low-poly diamond crystal.
    static func facetedDiamond(
        radius: CGFloat,
        topHeight: CGFloat,
        bottomHeight: CGFloat,
        segments: Int = 8,
        color: NSColor,
        emission: NSColor? = nil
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

        let coralRed = NSColor(red: 0.96, green: 0.29, blue: 0.28, alpha: 1.0)
        return buildFlatMesh(
            triangles: tris,
            color: coralRed,
            metalness: 0.35,
            roughness: 0.28,
            emission: NSColor(red: 0.35, green: 0.06, blue: 0.05, alpha: 1.0)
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

        let gold = NSColor(red: 1.0, green: 0.87, blue: 0.42, alpha: 1.0)
        return buildFlatMesh(
            triangles: tris,
            color: gold,
            metalness: 0.7,
            roughness: 0.15,
            emission: NSColor(red: 0.85, green: 0.62, blue: 0.15, alpha: 1.0)
        )
    }

    // MARK: - Detailed Gold Bullion & Coins Helpers

    /// Detailed bank gold ingot with chamfered body + recessed top lip + raised mint stamp bar.
    static func makeDetailedGoldIngot(scale: CGFloat = 1.0) -> SCNNode {
        let ingot = SCNNode()
        let richGold = NSColor(red: 0.98, green: 0.77, blue: 0.21, alpha: 1.0)
        let brightGold = NSColor(red: 1.0, green: 0.85, blue: 0.34, alpha: 1.0)
        let deepGold = NSColor(red: 0.86, green: 0.62, blue: 0.14, alpha: 1.0)

        // Base trapezoidal bullion bar
        let base = SCNNode(geometry: facetedIngot(width: 0.68 * scale, height: 0.17 * scale, depth: 0.34 * scale, taper: 0.72, color: richGold))
        ingot.addChildNode(base)

        // Recessed inner top lip for authentic stamped-bar silhouette
        let topPlate = SCNNode(geometry: facetedIngot(width: 0.44 * scale, height: 0.032 * scale, depth: 0.20 * scale, taper: 0.88, color: deepGold))
        topPlate.position = SCNVector3(0, 0.095 * scale, 0)
        ingot.addChildNode(topPlate)

        // Raised center gold mint emblem ridge
        let stamp = SCNNode(geometry: facetedIngot(width: 0.24 * scale, height: 0.025 * scale, depth: 0.10 * scale, taper: 0.78, color: brightGold))
        stamp.position = SCNVector3(0, 0.112 * scale, 0)
        ingot.addChildNode(stamp)

        return ingot
    }

    /// Small low-poly faceted gold coin stack.
    static func makeGoldCoinStack(count: Int, radius: CGFloat = 0.085) -> SCNNode {
        let stack = SCNNode()
        let coinGold = NSColor(red: 1.0, green: 0.82, blue: 0.26, alpha: 1.0)
        let coinRim = NSColor(red: 0.90, green: 0.66, blue: 0.16, alpha: 1.0)
        for i in 0..<count {
            let coin = SCNNode(
                geometry: facetedDisc(
                    radius: radius,
                    depth: 0.032,
                    bevel: 0.008,
                    segments: 8,
                    color: i % 2 == 0 ? coinGold : coinRim,
                    metalness: 0.88,
                    roughness: 0.20
                )
            )
            coin.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, CGFloat(i) * 0.4)
            let jitterX = CGFloat((i % 2 == 0 ? 1 : -1)) * 0.008
            let jitterZ = CGFloat((i % 3 == 0 ? -1 : 1)) * 0.006
            coin.position = SCNVector3(jitterX, CGFloat(i) * 0.034, jitterZ)
            stack.addChildNode(coin)
        }
        return stack
    }

    // MARK: - Complete Low-Poly Loot Models

    static func makeLootNode(for item: LootItem) -> SCNNode {
        switch item {
        case .goldenDuck: return makeGoldenDuckNode()
        case .goldIngots: return makeGoldIngotsNode()
        case .emeraldDiamond: return makeEmeraldDiamondNode()
        case .obsidianCat: return makeObsidianCatNode()
        }
    }

    private static func makeGoldenDuckNode() -> SCNNode {
        let root = SCNNode()
        let duckGold = NSColor(red: 0.99, green: 0.79, blue: 0.22, alpha: 1.0)
        let wingGold = NSColor(red: 0.92, green: 0.68, blue: 0.14, alpha: 1.0)
        let beakOrange = NSColor(red: 0.97, green: 0.44, blue: 0.14, alpha: 1.0)
        let beakDark = NSColor(red: 0.84, green: 0.34, blue: 0.10, alpha: 1.0)
        let eyeDark = NSColor(red: 0.07, green: 0.08, blue: 0.11, alpha: 1.0)
        let whiteGlint = NSColor(white: 0.98, alpha: 1.0)

        let duck = SCNNode()
        duck.position = SCNVector3(-0.24, -0.06, 0.08)

        // Sculpted low-poly body + rounded chest
        let body = SCNNode(geometry: facetedEllipsoid(rx: 0.40, ry: 0.29, rz: 0.31, rings: 6, sectors: 10, color: duckGold, metalness: 0.72, roughness: 0.24))
        body.position = SCNVector3(0.0, -0.18, 0.0)
        duck.addChildNode(body)

        let chest = SCNNode(geometry: facetedEllipsoid(rx: 0.24, ry: 0.22, rz: 0.24, rings: 5, sectors: 8, color: duckGold, metalness: 0.72, roughness: 0.24))
        chest.position = SCNVector3(0.18, -0.08, 0.0)
        duck.addChildNode(chest)

        // Head + cute top feather tuft
        let head = SCNNode(geometry: facetedEllipsoid(rx: 0.24, ry: 0.23, rz: 0.22, rings: 5, sectors: 9, color: duckGold, metalness: 0.72, roughness: 0.24))
        head.position = SCNVector3(0.20, 0.16, 0.0)
        duck.addChildNode(head)

        let tuft = SCNNode(geometry: facetedDiamond(radius: 0.065, topHeight: 0.02, bottomHeight: 0.13, segments: 5, color: wingGold))
        tuft.position = SCNVector3(0.16, 0.40, 0.0)
        tuft.eulerAngles = SCNVector3(0, 0, 2.75)
        duck.addChildNode(tuft)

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
        let tail = SCNNode(geometry: facetedIngot(width: 0.20, height: 0.17, depth: 0.15, taper: 0.28, color: wingGold))
        tail.position = SCNVector3(-0.37, -0.02, 0.0)
        tail.eulerAngles = SCNVector3(0, 0, 0.62)
        duck.addChildNode(tail)

        // Layered low-poly wings
        for side: CGFloat in [-1, 1] {
            let wing = SCNNode(geometry: facetedEllipsoid(rx: 0.24, ry: 0.13, rz: 0.085, rings: 4, sectors: 7, color: wingGold, metalness: 0.76, roughness: 0.22))
            wing.position = SCNVector3(-0.04, -0.14, side * 0.29)
            wing.eulerAngles = SCNVector3(0, side * 0.18, 0.16)
            duck.addChildNode(wing)
        }

        // Glossy eyes with white sparkle highlight
        for side: CGFloat in [-1, 1] {
            let eye = SCNNode(geometry: facetedEllipsoid(rx: 0.042, ry: 0.046, rz: 0.038, rings: 4, sectors: 6, color: eyeDark, metalness: 0.1, roughness: 0.08))
            eye.position = SCNVector3(0.32, 0.21, side * 0.17)
            duck.addChildNode(eye)

            let glint = SCNNode(geometry: facetedEllipsoid(rx: 0.015, ry: 0.015, rz: 0.015, rings: 3, sectors: 5, color: whiteGlint, metalness: 0.0, roughness: 0.1, emission: whiteGlint))
            glint.position = SCNVector3(0.345, 0.228, side * 0.19)
            duck.addChildNode(glint)
        }
        duck.eulerAngles = SCNVector3(0, -0.22, 0)
        root.addChildNode(duck)

        // Detailed Gold Ingot mini-pyramid right beside the duck!
        let bar1 = makeDetailedGoldIngot(scale: 0.82)
        bar1.position = SCNVector3(0.36, -0.44, -0.08)
        bar1.eulerAngles = SCNVector3(0, 0.28, 0)
        root.addChildNode(bar1)

        let bar2 = makeDetailedGoldIngot(scale: 0.82)
        bar2.position = SCNVector3(0.42, -0.44, 0.22)
        bar2.eulerAngles = SCNVector3(0, 0.12, 0)
        root.addChildNode(bar2)

        let barTop = makeDetailedGoldIngot(scale: 0.80)
        barTop.position = SCNVector3(0.38, -0.30, 0.07)
        barTop.eulerAngles = SCNVector3(0, 0.20, 0)
        root.addChildNode(barTop)

        // Scattered gold coins in front
        let coins1 = makeGoldCoinStack(count: 4, radius: 0.075)
        coins1.position = SCNVector3(-0.02, -0.50, 0.42)
        root.addChildNode(coins1)

        let coins2 = makeGoldCoinStack(count: 2, radius: 0.072)
        coins2.position = SCNVector3(0.16, -0.50, 0.46)
        root.addChildNode(coins2)

        root.eulerAngles = SCNVector3(0.10, -0.28, 0)
        return root
    }

    private static func makeGoldIngotsNode() -> SCNNode {
        let root = SCNNode()

        // 6-Bar Bank Bullion Pyramid (3 bottom + 2 middle + 1 gleaming crown bar)
        let row1: [(SCNVector3, CGFloat)] = [
            (SCNVector3(-0.42, -0.42,  0.14),  0.08),
            (SCNVector3( 0.00, -0.42,  0.16), -0.03),
            (SCNVector3( 0.42, -0.42,  0.12), -0.09)
        ]
        for (pos, ry) in row1 {
            let bar = makeDetailedGoldIngot(scale: 0.92)
            bar.position = pos
            bar.eulerAngles = SCNVector3(0, ry + CGFloat.pi / 2, 0)
            root.addChildNode(bar)
        }

        let row2: [(SCNVector3, CGFloat)] = [
            (SCNVector3(-0.21, -0.25,  0.10),  0.04),
            (SCNVector3( 0.21, -0.25,  0.10), -0.05)
        ]
        for (pos, ry) in row2 {
            let bar = makeDetailedGoldIngot(scale: 0.90)
            bar.position = pos
            bar.eulerAngles = SCNVector3(0, ry + CGFloat.pi / 2, 0)
            root.addChildNode(bar)
        }

        let topBar = makeDetailedGoldIngot(scale: 0.90)
        topBar.position = SCNVector3(0.0, -0.08, 0.08)
        topBar.eulerAngles = SCNVector3(0, 0.14 + CGFloat.pi / 2, 0)
        root.addChildNode(topBar)

        // Bonus angled gold bar & coin stacks flanking the pyramid
        let frontCoinsL = makeGoldCoinStack(count: 5, radius: 0.08)
        frontCoinsL.position = SCNVector3(-0.54, -0.48, 0.44)
        root.addChildNode(frontCoinsL)

        let frontCoinsR = makeGoldCoinStack(count: 3, radius: 0.078)
        frontCoinsR.position = SCNVector3(0.52, -0.48, 0.42)
        root.addChildNode(frontCoinsR)

        let singleCoin = makeGoldCoinStack(count: 1, radius: 0.08)
        singleCoin.position = SCNVector3(-0.34, -0.48, 0.50)
        root.addChildNode(singleCoin)

        // Small floating emerald gem hovering above the bullion stack
        let miniGem = SCNNode(
            geometry: facetedDiamond(
                radius: 0.14,
                topHeight: 0.07,
                bottomHeight: 0.16,
                segments: 6,
                color: NSColor(red: 0.18, green: 0.95, blue: 0.68, alpha: 1.0),
                emission: NSColor(red: 0.05, green: 0.30, blue: 0.20, alpha: 1.0)
            )
        )
        miniGem.position = SCNVector3(0, 0.24, 0.08)
        root.addChildNode(miniGem)

        root.eulerAngles = SCNVector3(0.14, -0.34, 0)
        return root
    }

    private static func makeEmeraldDiamondNode() -> SCNNode {
        let root = SCNNode()
        let emerald = NSColor(red: 0.16, green: 0.94, blue: 0.66, alpha: 1.0)
        let emit = NSColor(red: 0.04, green: 0.28, blue: 0.18, alpha: 1.0)
        let crownGold = NSColor(red: 0.98, green: 0.77, blue: 0.22, alpha: 1.0)

        // Ornate golden ring pedestal + 4 low-poly prongs cradling the crystal
        let settingBase = SCNNode(
            geometry: facetedRing(
                innerRadius: 0.22,
                outerRadius: 0.36,
                depth: 0.12,
                bevel: 0.03,
                segments: 8,
                color: crownGold,
                metalness: 0.85,
                roughness: 0.22
            )
        )
        settingBase.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
        settingBase.position = SCNVector3(0, -0.42, 0)
        root.addChildNode(settingBase)

        for i in 0..<4 {
            let angle = CGFloat(i) / 4.0 * .pi * 2 + .pi / 4.0
            let prong = SCNNode(geometry: facetedIngot(width: 0.07, height: 0.36, depth: 0.07, taper: 0.6, color: crownGold))
            prong.position = SCNVector3(cos(angle) * 0.32, -0.22, sin(angle) * 0.32)
            prong.eulerAngles = SCNVector3(sin(angle) * 0.28, 0, -cos(angle) * 0.28)
            root.addChildNode(prong)
        }

        // Brilliant-cut emerald gem
        let gem = SCNNode(geometry: facetedDiamond(radius: 0.48, topHeight: 0.24, bottomHeight: 0.50, segments: 8, color: emerald, emission: emit))
        gem.position = SCNVector3(0, 0.10, 0)
        root.addChildNode(gem)

        // Flanked by two detailed gold ingots & coins!
        let leftBar = makeDetailedGoldIngot(scale: 0.78)
        leftBar.position = SCNVector3(-0.50, -0.44, 0.24)
        leftBar.eulerAngles = SCNVector3(0, 0.52, 0)
        root.addChildNode(leftBar)

        let rightBar = makeDetailedGoldIngot(scale: 0.78)
        rightBar.position = SCNVector3(0.50, -0.44, 0.24)
        rightBar.eulerAngles = SCNVector3(0, -0.52, 0)
        root.addChildNode(rightBar)

        let coins = makeGoldCoinStack(count: 3, radius: 0.072)
        coins.position = SCNVector3(0.0, -0.49, 0.44)
        root.addChildNode(coins)

        root.eulerAngles = SCNVector3(0.12, -0.22, 0)
        return root
    }

    private static func makeObsidianCatNode() -> SCNNode {
        let root = SCNNode()
        let fur = NSColor(red: 0.21, green: 0.25, blue: 0.35, alpha: 1.0)
        let bellyFur = NSColor(red: 0.30, green: 0.35, blue: 0.46, alpha: 1.0)
        let innerEarPink = NSColor(red: 0.94, green: 0.55, blue: 0.62, alpha: 1.0)
        let goldCollar = NSColor(red: 0.98, green: 0.76, blue: 0.22, alpha: 1.0)
        let eyeGlow = NSColor(red: 0.22, green: 0.96, blue: 0.64, alpha: 1.0)
        let pupilDark = NSColor(red: 0.05, green: 0.07, blue: 0.10, alpha: 1.0)

        let cat = SCNNode()
        cat.position = SCNVector3(-0.22, -0.02, 0.04)

        // Seated body + lighter chest patch
        let body = SCNNode(geometry: facetedEllipsoid(rx: 0.29, ry: 0.36, rz: 0.27, rings: 5, sectors: 8, color: fur, metalness: 0.32, roughness: 0.46))
        body.position = SCNVector3(0, -0.18, 0)
        cat.addChildNode(body)

        let chest = SCNNode(geometry: facetedEllipsoid(rx: 0.16, ry: 0.22, rz: 0.12, rings: 4, sectors: 7, color: bellyFur, metalness: 0.25, roughness: 0.50))
        chest.position = SCNVector3(0, -0.18, 0.20)
        cat.addChildNode(chest)

        // Cute front paws
        for side: CGFloat in [-1, 1] {
            let paw = SCNNode(geometry: facetedEllipsoid(rx: 0.085, ry: 0.065, rz: 0.11, rings: 4, sectors: 6, color: bellyFur, metalness: 0.25, roughness: 0.48))
            paw.position = SCNVector3(side * 0.11, -0.46, 0.21)
            cat.addChildNode(paw)
        }

        // Golden collar + dangling bell
        let collar = SCNNode(geometry: facetedRing(innerRadius: 0.16, outerRadius: 0.22, depth: 0.065, bevel: 0.02, segments: 10, color: goldCollar, metalness: 0.85, roughness: 0.20))
        collar.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
        collar.position = SCNVector3(0, 0.12, 0.02)
        cat.addChildNode(collar)

        let bell = SCNNode(geometry: facetedEllipsoid(rx: 0.058, ry: 0.058, rz: 0.058, rings: 4, sectors: 7, color: goldCollar, metalness: 0.90, roughness: 0.18))
        bell.position = SCNVector3(0, 0.05, 0.23)
        cat.addChildNode(bell)

        // Head + subtle snout + tiny pink nose
        let head = SCNNode(geometry: facetedEllipsoid(rx: 0.25, ry: 0.21, rz: 0.23, rings: 5, sectors: 9, color: fur, metalness: 0.32, roughness: 0.44))
        head.position = SCNVector3(0, 0.30, 0.05)
        cat.addChildNode(head)

        let snout = SCNNode(geometry: facetedEllipsoid(rx: 0.10, ry: 0.075, rz: 0.08, rings: 4, sectors: 7, color: bellyFur, metalness: 0.25, roughness: 0.48))
        snout.position = SCNVector3(0, 0.24, 0.24)
        cat.addChildNode(snout)

        let nose = SCNNode(geometry: facetedDiamond(radius: 0.036, topHeight: 0.01, bottomHeight: 0.04, segments: 4, color: innerEarPink))
        nose.position = SCNVector3(0, 0.265, 0.31)
        nose.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
        cat.addChildNode(nose)

        // Pointy triangular ears + pink inner triangles
        for side: CGFloat in [-1, 1] {
            let ear = SCNNode(geometry: facetedDiamond(radius: 0.10, topHeight: 0.02, bottomHeight: 0.22, segments: 4, color: fur))
            ear.eulerAngles = SCNVector3(0, 0, side * -0.26 + CGFloat.pi)
            ear.position = SCNVector3(side * 0.16, 0.51, 0.04)
            cat.addChildNode(ear)

            let innerEar = SCNNode(geometry: facetedDiamond(radius: 0.055, topHeight: 0.01, bottomHeight: 0.13, segments: 4, color: innerEarPink))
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

        let tailTip = SCNNode(geometry: facetedEllipsoid(rx: 0.055, ry: 0.08, rz: 0.055, rings: 4, sectors: 6, color: bellyFur, metalness: 0.25, roughness: 0.45))
        tailTip.position = SCNVector3(-0.40, 0.08, -0.03)
        tailTip.eulerAngles = SCNVector3(0, 0, -0.35)
        cat.addChildNode(tailTip)

        cat.eulerAngles = SCNVector3(0, 0.22, 0)
        root.addChildNode(cat)

        // Personal Gold Ingot Stack & Coins next to the cat!
        let goldBar1 = makeDetailedGoldIngot(scale: 0.85)
        goldBar1.position = SCNVector3(0.36, -0.44, 0.12)
        goldBar1.eulerAngles = SCNVector3(0, -0.30, 0)
        root.addChildNode(goldBar1)

        let goldBar2 = makeDetailedGoldIngot(scale: 0.82)
        goldBar2.position = SCNVector3(0.38, -0.29, 0.10)
        goldBar2.eulerAngles = SCNVector3(0, 0.18, 0)
        root.addChildNode(goldBar2)

        let coins = makeGoldCoinStack(count: 4, radius: 0.075)
        coins.position = SCNVector3(0.08, -0.49, 0.38)
        root.addChildNode(coins)

        root.eulerAngles = SCNVector3(0.08, -0.18, 0)
        return root
    }

    // MARK: - High-DPI Procedural Dial Face Texture

    static func makeDialFaceImage(tickCount: Int = VaultConfig.tickCount, isBlindMode: Bool) -> NSImage {
        let size = CGSize(width: 1024, height: 1024)
        let image = NSImage(size: size)
        image.lockFocus()

        guard let ctx = NSGraphicsContext.current?.cgContext else {
            image.unlockFocus()
            return image
        }

        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        let radius = size.width * 0.49

        ctx.clear(CGRect(origin: .zero, size: size))
        ctx.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: false)
        ctx.clip()

        // Matte faceted radial background
        let colors = [
            NSColor(red: 0.17, green: 0.20, blue: 0.27, alpha: 1.0).cgColor,
            NSColor(red: 0.11, green: 0.13, blue: 0.18, alpha: 1.0).cgColor
        ] as CFArray
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.0, 1.0]) {
            ctx.drawRadialGradient(gradient, startCenter: center, startRadius: 40, endCenter: center, endRadius: radius, options: [.drawsAfterEndLocation])
        }

        // Subtle low-poly pie facet wedges for texture depth
        let wedgeCount = 20
        for i in 0..<wedgeCount {
            let a0 = CGFloat(i) / CGFloat(wedgeCount) * .pi * 2
            let a1 = CGFloat(i + 1) / CGFloat(wedgeCount) * .pi * 2
            ctx.beginPath()
            ctx.move(to: center)
            ctx.addArc(center: center, radius: radius, startAngle: a0, endAngle: a1, clockwise: false)
            ctx.closePath()
            let shade: CGFloat = (i % 2 == 0) ? 0.035 : 0.0
            ctx.setFillColor(NSColor.white.withAlphaComponent(shade).cgColor)
            ctx.fillPath()
        }

        // Outer golden hairline track
        ctx.setStrokeColor(NSColor(red: 0.96, green: 0.74, blue: 0.26, alpha: isBlindMode ? 0.18 : 0.80).cgColor)
        ctx.setLineWidth(6)
        ctx.addArc(center: center, radius: radius * 0.935, startAngle: 0, endAngle: .pi * 2, clockwise: false)
        ctx.strokePath()

        if !isBlindMode {
            // Classic 0..99 bank vault dial: major ticks + numbers every 10, medium ticks every 5, fine ticks every 1
            for i in 0..<tickCount {
                let angle = (.pi / 2.0) - (CGFloat(i) / CGFloat(tickCount) * .pi * 2.0)
                let isMajor = (i % VaultConfig.majorLabelStep == 0)
                let isMedium = !isMajor && (i % VaultConfig.mediumTickStep == 0)
                let outerR = radius * 0.90
                let innerR: CGFloat
                let lineWidth: CGFloat
                let strokeColor: CGColor

                if isMajor {
                    innerR = radius * 0.785
                    lineWidth = 7.0
                    strokeColor = NSColor(red: 0.99, green: 0.82, blue: 0.40, alpha: 0.98).cgColor
                } else if isMedium {
                    innerR = radius * 0.82
                    lineWidth = 4.2
                    strokeColor = NSColor(red: 0.94, green: 0.84, blue: 0.58, alpha: 0.72).cgColor
                } else {
                    innerR = radius * 0.855
                    lineWidth = 2.4
                    strokeColor = NSColor(white: 0.84, alpha: 0.36).cgColor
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

                if isMajor {
                    let labelR = radius * 0.675
                    let textPos = CGPoint(x: center.x + cos(angle) * labelR, y: center.y + sin(angle) * labelR)
                    let str = "\(i)" as NSString
                    let font = NSFont.monospacedSystemFont(ofSize: 38, weight: .bold)
                    let attrs: [NSAttributedString.Key: Any] = [
                        .font: font,
                        .foregroundColor: i == 0
                            ? NSColor(red: 1.0, green: 0.84, blue: 0.38, alpha: 1.0)
                            : NSColor(white: 0.92, alpha: 0.92)
                    ]
                    let textSize = str.size(withAttributes: attrs)
                    ctx.saveGState()
                    ctx.translateBy(x: textPos.x, y: textPos.y)
                    ctx.rotate(by: angle - .pi / 2.0)
                    str.draw(at: CGPoint(x: -textSize.width * 0.5, y: -textSize.height * 0.5), withAttributes: attrs)
                    ctx.restoreGState()
                }
            }
        } else {
            // Blind mode subtle geometric compass ticks only (no numbers)
            for i in 0..<10 {
                let angle = CGFloat(i) / 10.0 * .pi * 2.0
                let p0 = CGPoint(x: center.x + cos(angle) * radius * 0.81, y: center.y + sin(angle) * radius * 0.81)
                let p1 = CGPoint(x: center.x + cos(angle) * radius * 0.88, y: center.y + sin(angle) * radius * 0.88)
                ctx.beginPath()
                ctx.move(to: p0)
                ctx.addLine(to: p1)
                ctx.setLineWidth(4)
                ctx.setStrokeColor(NSColor(white: 0.7, alpha: 0.16).cgColor)
                ctx.strokePath()
            }
        }

        image.unlockFocus()
        return image
    }
}
