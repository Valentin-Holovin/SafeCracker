import AppKit
import Foundation
import SceneKit

@MainActor
final class VaultSceneController {
    let scene = SCNScene()

    private let cameraNode = SCNNode()
    private let vaultRootNode = SCNNode()
    private let doorPivotNode = SCNNode()
    private let dialAssemblyNode = SCNNode()
    private let dialFaceNode = SCNNode()
    private let centerHubNode = SCNNode()
    private let glowRingNode = SCNNode()
    private let pointerNode = SCNNode()
    private var boltNodes: [SCNNode] = []
    private let lootContainerNode = SCNNode()
    private let lootTurntableNode = SCNNode()
    private let sparklesContainerNode = SCNNode()
    private let interiorLightNode = SCNNode()
    private let interiorFillLightNode = SCNNode()
    private let lampBulbNode = SCNNode()

    private var isDoorOpen = false
    private var lootInspectYaw: CGFloat = 0.0

    private let hingeX: CGFloat = -1.62

    init() {
        setupScene()
    }

    private func setupScene() {
        scene.background.contents = NSColor.clear
        // Procedural studio reflection map brings PBR low-poly steel & 24K gold facets to life!
        scene.lightingEnvironment.contents = LowPolyGeometry.makeStudioEnvironmentImage()
        scene.lightingEnvironment.intensity = 0.68

        setupCamera()
        setupLights()
        buildVaultFrameAndChamber()
        buildHingedDoorAndDial()
        buildSparkles()

        scene.rootNode.addChildNode(vaultRootNode)
    }

    private func setupCamera() {
        let camera = SCNCamera()
        camera.fieldOfView = 35
        camera.zNear = 0.1
        camera.zFar = 50.0
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 0.02, 6.85)
        cameraNode.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(cameraNode)
    }

    private func setupLights() {
        // Cool studio key light (top-left) to carve crisp low-poly facets
        let keyLight = SCNLight()
        keyLight.type = .directional
        keyLight.color = NSColor(red: 0.92, green: 0.95, blue: 1.0, alpha: 1.0)
        keyLight.intensity = 460
        let keyNode = SCNNode()
        keyNode.light = keyLight
        keyNode.eulerAngles = SCNVector3(-0.62, 0.52, 0)
        scene.rootNode.addChildNode(keyNode)

        // Subtle warm rim light (bottom-right)
        let rimLight = SCNLight()
        rimLight.type = .directional
        rimLight.color = NSColor(red: 1.0, green: 0.78, blue: 0.45, alpha: 1.0)
        rimLight.intensity = 220
        let rimNode = SCNNode()
        rimNode.light = rimLight
        rimNode.eulerAngles = SCNVector3(0.55, -0.78, 0)
        scene.rootNode.addChildNode(rimNode)

        // Soft cool ambient fill
        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.color = NSColor(red: 0.24, green: 0.30, blue: 0.44, alpha: 1.0)
        ambient.intensity = 135
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        // Warm golden overhead chamber light (rich museum showcase pool, zero blowout!)
        let innerLight = SCNLight()
        innerLight.type = .omni
        innerLight.color = NSColor(red: 1.0, green: 0.74, blue: 0.34, alpha: 1.0)
        innerLight.intensity = 12
        innerLight.attenuationStartDistance = 0.32
        innerLight.attenuationEndDistance = 1.95
        innerLight.attenuationFalloffExponent = 2.0
        interiorLightNode.light = innerLight
        interiorLightNode.position = SCNVector3(0.06, 0.76, -0.35)
        vaultRootNode.addChildNode(interiorLightNode)

        // Subtle warm bounce fill from lower front to sculpt front facets cleanly
        let fillLight = SCNLight()
        fillLight.type = .omni
        fillLight.color = NSColor(red: 1.0, green: 0.76, blue: 0.44, alpha: 1.0)
        fillLight.intensity = 0
        fillLight.attenuationStartDistance = 0.30
        fillLight.attenuationEndDistance = 1.65
        fillLight.attenuationFalloffExponent = 2.0
        interiorFillLightNode.light = fillLight
        interiorFillLightNode.position = SCNVector3(-0.32, -0.10, 0.05)
        vaultRootNode.addChildNode(interiorFillLightNode)
    }

    private func buildVaultFrameAndChamber() {
        let gunmetal = NSColor(red: 0.22, green: 0.26, blue: 0.34, alpha: 1.0)
        let darkSteel = NSColor(red: 0.12, green: 0.14, blue: 0.20, alpha: 1.0)
        // Deep espresso-bronze/plum faceted vault back wall so 24K gold & emerald loot POP dramatically!
        let vaultBackColor = NSColor(red: 0.16, green: 0.12, blue: 0.14, alpha: 1.0)

        // Heavy chunky 16-sided outer vault collar
        let outerFrame = SCNNode(
            geometry: LowPolyGeometry.facetedRing(
                innerRadius: 1.38,
                outerRadius: 1.84,
                depth: 0.56,
                bevel: 0.14,
                segments: 16,
                color: gunmetal,
                metalness: 0.68,
                roughness: 0.30
            )
        )
        outerFrame.position = SCNVector3(0, 0, -0.10)
        vaultRootNode.addChildNode(outerFrame)

        // Sculpted outer steel hinge & armor lugs around the vault frame
        for i in 0..<8 {
            let angle = CGFloat(i) / 8.0 * .pi * 2
            let lug = SCNNode(
                geometry: LowPolyGeometry.facetedDisc(
                    radius: 0.105,
                    depth: 0.12,
                    bevel: 0.03,
                    segments: 6,
                    color: NSColor(red: 0.32, green: 0.37, blue: 0.48, alpha: 1.0),
                    metalness: 0.76,
                    roughness: 0.26
                )
            )
            lug.position = SCNVector3(cos(angle) * 1.66, sin(angle) * 1.66, 0.15)
            vaultRootNode.addChildNode(lug)
        }

        // Inner chamber cylinder sleeve (meets outerFrame cleanly without overlap)
        let chamberWall = SCNNode(
            geometry: LowPolyGeometry.facetedRing(
                innerRadius: 1.32,
                outerRadius: 1.44,
                depth: 1.12,
                bevel: 0.03,
                segments: 16,
                color: darkSteel,
                metalness: 0.45,
                roughness: 0.52
            )
        )
        chamberWall.position = SCNVector3(0, 0, -0.92)
        vaultRootNode.addChildNode(chamberWall)

        // Inner golden doorway trim ring
        let innerTrim = SCNNode(
            geometry: LowPolyGeometry.facetedRing(
                innerRadius: 1.30,
                outerRadius: 1.38,
                depth: 0.08,
                bevel: 0.02,
                segments: 16,
                color: NSColor(red: 0.88, green: 0.65, blue: 0.18, alpha: 1.0),
                metalness: 0.82,
                roughness: 0.26
            )
        )
        innerTrim.position = SCNVector3(0, 0, -0.36)
        vaultRootNode.addChildNode(innerTrim)

        // 6 chamfered brass structural ribs lining the circular vault interior
        for i in 0..<6 {
            let angle = CGFloat(i) / 6.0 * .pi * 2 + .pi / 6.0
            let rib = SCNNode(
                geometry: LowPolyGeometry.facetedIngot(
                    width: 0.08,
                    height: 0.10,
                    depth: 0.96,
                    taper: 0.82,
                    color: NSColor(red: 0.42, green: 0.34, blue: 0.18, alpha: 1.0)
                )
            )
            rib.position = SCNVector3(cos(angle) * 1.26, sin(angle) * 1.26, -0.88)
            rib.eulerAngles = SCNVector3(0, 0, angle + CGFloat.pi / 2)
            vaultRootNode.addChildNode(rib)
        }

        // Overhead miniature brass dome vault lamp fixture + glowing warm lens
        let lampHousing = SCNNode(
            geometry: LowPolyGeometry.facetedDisc(
                radius: 0.24,
                depth: 0.12,
                bevel: 0.04,
                segments: 8,
                color: NSColor(red: 0.72, green: 0.54, blue: 0.18, alpha: 1.0),
                metalness: 0.80,
                roughness: 0.26
            )
        )
        lampHousing.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
        lampHousing.position = SCNVector3(0, 1.18, -0.62)
        vaultRootNode.addChildNode(lampHousing)

        lampBulbNode.geometry = LowPolyGeometry.facetedEllipsoid(
            rx: 0.16,
            ry: 0.07,
            rz: 0.16,
            rings: 4,
            sectors: 8,
            color: NSColor(red: 1.0, green: 0.92, blue: 0.68, alpha: 1.0),
            metalness: 0.0,
            roughness: 0.1,
            emission: NSColor(red: 1.0, green: 0.80, blue: 0.32, alpha: 1.0)
        )
        lampBulbNode.position = SCNVector3(0, 1.11, -0.62)
        lampBulbNode.opacity = 0.25
        vaultRootNode.addChildNode(lampBulbNode)

        // Faceted triangulated dark bronze-plum back wall inside vault (high-contrast luxury showcase!)
        let backWall = SCNNode(
            geometry: LowPolyGeometry.facetedBackWall(radius: 1.34, rings: 3, sectors: 14, color: vaultBackColor)
        )
        backWall.position = SCNVector3(0, 0, -1.36)
        vaultRootNode.addChildNode(backWall)

        // Royal ornate pedestal base (matte brass feet + chamfered gold rim + deep crimson velvet cushion!)
        let goldBase = SCNNode(
            geometry: LowPolyGeometry.facetedIngot(
                width: 1.78,
                height: 0.16,
                depth: 1.10,
                taper: 0.92,
                color: NSColor(red: 0.82, green: 0.60, blue: 0.16, alpha: 1.0)
            )
        )
        goldBase.position = SCNVector3(0, -0.82, -0.64)
        vaultRootNode.addChildNode(goldBase)

        // Deep royal crimson velvet display cushion (dramatically pops all 24K gold & emerald treasures!)
        let velvetCushion = SCNNode(
            geometry: LowPolyGeometry.facetedIngot(
                width: 1.62,
                height: 0.14,
                depth: 0.98,
                taper: 0.90,
                color: NSColor(red: 0.44, green: 0.09, blue: 0.18, alpha: 1.0)
            )
        )
        velvetCushion.position = SCNVector3(0, -0.68, -0.64)
        vaultRootNode.addChildNode(velvetCushion)

        // Subtle tufted golden cord piping around velvet cushion edge
        let cushionPiping = SCNNode(
            geometry: LowPolyGeometry.facetedIngot(
                width: 1.50,
                height: 0.025,
                depth: 0.90,
                taper: 0.96,
                color: NSColor(red: 0.96, green: 0.74, blue: 0.22, alpha: 1.0)
            )
        )
        cushionPiping.position = SCNVector3(0, -0.605, -0.64)
        vaultRootNode.addChildNode(cushionPiping)

        // Loot turntable + showcase resting directly on the crimson velvet cushion
        lootContainerNode.position = SCNVector3(0.0, -0.08, -0.52)
        lootContainerNode.scale = SCNVector3(1.08, 1.08, 1.08)
        lootContainerNode.addChildNode(lootTurntableNode)
        vaultRootNode.addChildNode(lootContainerNode)
        setLoot(.goldenDuck)
    }

    private func buildHingedDoorAndDial() {
        let slateSteel = NSColor(red: 0.27, green: 0.31, blue: 0.40, alpha: 1.0)
        let darkHub = NSColor(red: 0.16, green: 0.19, blue: 0.26, alpha: 1.0)
        let accentGold = NSColor(red: 0.96, green: 0.74, blue: 0.26, alpha: 1.0)

        // Pivot sits at the left edge of the vault frame so swinging Y opens the door left
        doorPivotNode.position = SCNVector3(hingeX, 0, 0.16)
        vaultRootNode.addChildNode(doorPivotNode)

        let doorCenter = SCNNode()
        doorCenter.position = SCNVector3(-hingeX, 0, 0)
        doorPivotNode.addChildNode(doorCenter)

        // Main faceted door slab
        let doorSlab = SCNNode(
            geometry: LowPolyGeometry.facetedDisc(
                radius: 1.48,
                depth: 0.32,
                bevel: 0.11,
                segments: 16,
                color: slateSteel,
                metalness: 0.65,
                roughness: 0.32
            )
        )
        doorCenter.addChildNode(doorSlab)

        // Decorative heavy rivets around outer door edge
        for i in 0..<8 {
            let angle = CGFloat(i) / 8.0 * .pi * 2 + .pi / 8.0
            let rivet = SCNNode(
                geometry: LowPolyGeometry.facetedDisc(
                    radius: 0.085,
                    depth: 0.08,
                    bevel: 0.025,
                    segments: 6,
                    color: NSColor(red: 0.36, green: 0.41, blue: 0.52, alpha: 1.0),
                    metalness: 0.78,
                    roughness: 0.26
                )
            )
            rivet.position = SCNVector3(cos(angle) * 1.32, sin(angle) * 1.32, 0.15)
            doorCenter.addChildNode(rivet)
        }

        // 6 Retractable locking bolts around the door perimeter
        boltNodes.removeAll()
        for i in 0..<6 {
            let angle = CGFloat(i) / 6.0 * .pi * 2 + .pi / 6.0
            let bolt = SCNNode(
                geometry: LowPolyGeometry.facetedDisc(
                    radius: 0.10,
                    depth: 0.42,
                    bevel: 0.025,
                    segments: 8,
                    color: NSColor(red: 0.62, green: 0.67, blue: 0.76, alpha: 1.0),
                    metalness: 0.85,
                    roughness: 0.22
                )
            )
            // Orient cylinder axis radially outward
            bolt.eulerAngles = SCNVector3(0, CGFloat.pi / 2, angle)
            bolt.position = SCNVector3(cos(angle) * 1.44, sin(angle) * 1.44, -0.02)
            doorCenter.addChildNode(bolt)
            boltNodes.append(bolt)
        }

        // Glowing faceted bezel trim ring
        glowRingNode.geometry = LowPolyGeometry.facetedRing(
            innerRadius: 1.18,
            outerRadius: 1.27,
            depth: 0.10,
            bevel: 0.025,
            segments: 16,
            color: accentGold,
            metalness: 0.6,
            roughness: 0.22,
            emission: NSColor(red: 0.55, green: 0.36, blue: 0.06, alpha: 1.0)
        )
        glowRingNode.position = SCNVector3(0, 0, 0.16)
        doorCenter.addChildNode(glowRingNode)

        // Back-side mini spoke wheel (visible when door swings open to the left!)
        let backWheel = SCNNode(
            geometry: LowPolyGeometry.facetedRing(
                innerRadius: 0.55,
                outerRadius: 0.74,
                depth: 0.12,
                bevel: 0.03,
                segments: 12,
                color: slateSteel,
                metalness: 0.72,
                roughness: 0.28
            )
        )
        backWheel.position = SCNVector3(0, 0, -0.28)
        doorCenter.addChildNode(backWheel)

        for i in 0..<6 {
            let spoke = SCNNode(
                geometry: LowPolyGeometry.facetedIngot(width: 1.32, height: 0.10, depth: 0.09, taper: 0.85, color: slateSteel)
            )
            spoke.eulerAngles = SCNVector3(0, 0, CGFloat(i) / 6.0 * .pi)
            spoke.position = SCNVector3(0, 0, -0.25)
            doorCenter.addChildNode(spoke)
        }

        // Fixed 12 o'clock low-poly red-gold pointer
        pointerNode.geometry = LowPolyGeometry.facetedPointer()
        pointerNode.position = SCNVector3(0, 1.24, 0.34)
        doorCenter.addChildNode(pointerNode)

        // Rotating Combination Dial Assembly
        dialAssemblyNode.position = SCNVector3(0, 0, 0.18)
        doorCenter.addChildNode(dialAssemblyNode)

        // Knurled outer dial wheel
        let dialOuter = SCNNode(
            geometry: LowPolyGeometry.facetedRing(
                innerRadius: 1.02,
                outerRadius: 1.17,
                depth: 0.18,
                bevel: 0.05,
                segments: 20,
                color: NSColor(red: 0.28, green: 0.33, blue: 0.43, alpha: 1.0),
                metalness: 0.72,
                roughness: 0.28
            )
        )
        dialAssemblyNode.addChildNode(dialOuter)

        // Solid dark backing disc behind the dial face
        let dialBacking = SCNNode(
            geometry: LowPolyGeometry.facetedDisc(
                radius: 1.05,
                depth: 0.10,
                bevel: 0.02,
                segments: 20,
                color: darkHub,
                metalness: 0.4,
                roughness: 0.45
            )
        )
        dialBacking.position = SCNVector3(0, 0, 0.0)
        dialAssemblyNode.addChildNode(dialBacking)

        // Dial face plane with crisp circular procedural tick texture (guaranteed upright UV)
        let facePlane = SCNPlane(width: 2.08, height: 2.08)
        let faceMat = SCNMaterial()
        faceMat.lightingModel = .physicallyBased
        faceMat.metalness.contents = 0.22
        faceMat.roughness.contents = 0.52
        faceMat.diffuse.contents = LowPolyGeometry.makeDialFaceImage()
        facePlane.materials = [faceMat]

        dialFaceNode.geometry = facePlane
        dialFaceNode.position = SCNVector3(0, 0, 0.068)
        dialAssemblyNode.addChildNode(dialFaceNode)

        // Octagonal tactile Center Hub Button with inlaid brass bezel collar (depresses on Force Touch!)
        let hubOuter = SCNNode(
            geometry: LowPolyGeometry.facetedDisc(
                radius: 0.56,
                depth: 0.18,
                bevel: 0.06,
                segments: 8,
                color: NSColor(red: 0.27, green: 0.32, blue: 0.43, alpha: 1.0),
                metalness: 0.74,
                roughness: 0.26
            )
        )
        centerHubNode.addChildNode(hubOuter)

        let hubBrassRim = SCNNode(
            geometry: LowPolyGeometry.facetedRing(
                innerRadius: 0.435,
                outerRadius: 0.49,
                depth: 0.055,
                bevel: 0.015,
                segments: 8,
                color: accentGold,
                metalness: 0.85,
                roughness: 0.22
            )
        )
        hubBrassRim.position = SCNVector3(0, 0, 0.088)
        centerHubNode.addChildNode(hubBrassRim)

        let hubCap = SCNNode(
            geometry: LowPolyGeometry.facetedDisc(
                radius: 0.435,
                depth: 0.05,
                bevel: 0.015,
                segments: 8,
                color: darkHub,
                metalness: 0.44,
                roughness: 0.38
            )
        )
        hubCap.position = SCNVector3(0, 0, 0.095)
        centerHubNode.addChildNode(hubCap)

        centerHubNode.position = SCNVector3(0, 0, 0.34)
        // Mount centerHubNode directly to doorCenter so the readout cap stays upright while the dial rotates!
        doorCenter.addChildNode(centerHubNode)
    }

    private func buildSparkles() {
        let positions: [SCNVector3] = [
            SCNVector3(-0.74,  0.52, -0.45),
            SCNVector3( 0.64,  0.58, -0.52),
            SCNVector3( 0.80, -0.02, -0.42),
            SCNVector3(-0.68, -0.14, -0.48),
            SCNVector3( 0.12,  0.76, -0.58),
            SCNVector3(-0.22,  0.42, -0.34),
            SCNVector3( 0.36,  0.22, -0.32),
            SCNVector3(-0.46,  0.68, -0.56),
            SCNVector3( 0.50, -0.26, -0.36),
            SCNVector3(-0.08,  0.58, -0.48)
        ]

        for (idx, pos) in positions.enumerated() {
            let star = SCNNode(geometry: LowPolyGeometry.facetedSparkle(size: 0.038 + CGFloat(idx % 3) * 0.016))
            star.position = pos
            let bob = SCNAction.sequence([
                SCNAction.moveBy(x: 0, y: 0.09, z: 0, duration: 1.1 + Double(idx) * 0.15),
                SCNAction.moveBy(x: 0, y: -0.09, z: 0, duration: 1.1 + Double(idx) * 0.15)
            ])
            bob.timingMode = .easeInEaseOut
            let pulse = SCNAction.sequence([
                SCNAction.scale(to: 1.25, duration: 0.9 + Double(idx % 4) * 0.2),
                SCNAction.scale(to: 0.65, duration: 0.9 + Double(idx % 4) * 0.2)
            ])
            pulse.timingMode = .easeInEaseOut
            let spin = SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 2.8 + Double(idx) * 0.35)
            star.runAction(.repeatForever(bob))
            star.runAction(.repeatForever(pulse))
            star.runAction(.repeatForever(spin))
            sparklesContainerNode.addChildNode(star)
        }
        sparklesContainerNode.opacity = 0.0
        vaultRootNode.addChildNode(sparklesContainerNode)
    }

    // MARK: - Live State Updates

    func updateDialAngle(_ degrees: Double) {
        // Positive clockwise rotation on screen = negative Z rotation in SceneKit
        // So dial number `i` rotates to the 12 o'clock pointer when turned clockwise!
        let radians = CGFloat(-degrees * .pi / 180.0)
        SCNTransaction.begin()
        SCNTransaction.animationDuration = 0.035
        dialAssemblyNode.eulerAngles.z = radians
        SCNTransaction.commit()
    }

    func updateForcePressure(_ pressure: Double) {
        let clamped = max(0.0, min(1.0, pressure))
        let zOffset = 0.34 - CGFloat(clamped) * 0.065
        let scale = 1.0 - CGFloat(clamped) * 0.05
        SCNTransaction.begin()
        SCNTransaction.animationDuration = 0.04
        centerHubNode.position.z = zOffset
        centerHubNode.scale = SCNVector3(scale, scale, 1.0)
        SCNTransaction.commit()
    }

    func updateBezelFeedback(_ flash: FeedbackFlash) {
        guard let mat = glowRingNode.geometry?.firstMaterial else { return }
        let emission: NSColor
        switch flash {
        case .lockSuccess:
            emission = NSColor(red: 0.12, green: 0.95, blue: 0.52, alpha: 1.0)
        case .wrongAttempt:
            emission = NSColor(red: 1.0, green: 0.16, blue: 0.18, alpha: 1.0)
        case .none:
            // Constant calm brass glow — ZERO visual target hints while searching!
            emission = NSColor(red: 0.36, green: 0.25, blue: 0.04, alpha: 1.0)
        }
        SCNTransaction.begin()
        SCNTransaction.animationDuration = 0.14
        mat.emission.contents = emission
        SCNTransaction.commit()
    }

    func playErrorShake() {
        let shake = SCNAction.sequence([
            SCNAction.moveBy(x: -0.14, y: 0, z: 0, duration: 0.04),
            SCNAction.moveBy(x:  0.28, y: 0, z: 0, duration: 0.05),
            SCNAction.moveBy(x: -0.24, y: 0, z: 0, duration: 0.05),
            SCNAction.moveBy(x:  0.18, y: 0, z: 0, duration: 0.05),
            SCNAction.moveBy(x: -0.08, y: 0, z: 0, duration: 0.04)
        ])
        vaultRootNode.runAction(shake)
    }

    func setLoot(_ item: LootItem, animatedSwap: Bool = false) {
        lootInspectYaw = 0
        lootTurntableNode.eulerAngles.y = 0
        lootTurntableNode.childNodes.forEach { $0.removeFromParentNode() }
        let node = LowPolyGeometry.makeLootNode(for: item)
        // Gentle turntable sway so all facets & gold ingots stay hero-angled toward the player
        let sway = SCNAction.sequence([
            SCNAction.rotateBy(x: 0, y: 0.36, z: 0, duration: 2.5),
            SCNAction.rotateBy(x: 0, y: -0.72, z: 0, duration: 5.0),
            SCNAction.rotateBy(x: 0, y: 0.36, z: 0, duration: 2.5)
        ])
        sway.timingMode = .easeInEaseOut
        node.runAction(.repeatForever(sway))
        if animatedSwap {
            node.scale = SCNVector3(0.72, 0.72, 0.72)
            node.opacity = 0.0
            lootTurntableNode.addChildNode(node)
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.28
            SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeOut)
            node.scale = SCNVector3(1.0, 1.0, 1.0)
            node.opacity = 1.0
            SCNTransaction.commit()
        } else {
            lootTurntableNode.addChildNode(node)
        }
    }

    func rotateLootTurntable(byRadians delta: CGFloat) {
        guard isDoorOpen else { return }
        lootInspectYaw += delta
        SCNTransaction.begin()
        SCNTransaction.animationDuration = 0.04
        lootTurntableNode.eulerAngles.y = lootInspectYaw
        SCNTransaction.commit()
    }

    func setDoorOpen(_ open: Bool, animated: Bool = true) {
        guard open != isDoorOpen || !animated else { return }
        isDoorOpen = open

        if !animated {
            doorPivotNode.eulerAngles.y = open ? -1.78 : 0.0
            cameraNode.position = open ? SCNVector3(-0.62, 0.06, 7.85) : SCNVector3(0, 0.02, 6.85)
            interiorLightNode.light?.intensity = open ? 98 : 12
            interiorFillLightNode.light?.intensity = open ? 38 : 0
            lampBulbNode.opacity = open ? 1.0 : 0.25
            sparklesContainerNode.opacity = open ? 1.0 : 0.0
            positionBolts(retracted: open, animated: false)
            return
        }

        if open {
            // Stage 1: Retract the 6 steel locking bolts inward
            positionBolts(retracted: true, animated: true)

            // Stage 2: Swing the heavy low-poly door open + warm golden bloom
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) { [weak self] in
                guard let self, self.isDoorOpen else { return }
                SCNTransaction.begin()
                SCNTransaction.animationDuration = 0.85
                SCNTransaction.animationTimingFunction = CAMediaTimingFunction(controlPoints: 0.22, 1.0, 0.36, 1.0)
                self.doorPivotNode.eulerAngles.y = -1.78
                self.cameraNode.position = SCNVector3(-0.62, 0.06, 7.85)
                self.interiorLightNode.light?.intensity = 98
                self.interiorFillLightNode.light?.intensity = 38
                self.lampBulbNode.opacity = 1.0
                self.sparklesContainerNode.opacity = 1.0
                SCNTransaction.commit()
            }
        } else {
            // Close door smoothly and extend bolts back out
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.45
            SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            doorPivotNode.eulerAngles.y = 0.0
            cameraNode.position = SCNVector3(0, 0.02, 6.85)
            interiorLightNode.light?.intensity = 12
            interiorFillLightNode.light?.intensity = 0
            lampBulbNode.opacity = 0.25
            sparklesContainerNode.opacity = 0.0
            SCNTransaction.commit()

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) { [weak self] in
                self?.positionBolts(retracted: false, animated: true)
            }
        }
    }

    private func positionBolts(retracted: Bool, animated: Bool) {
        let radius: CGFloat = retracted ? 1.16 : 1.44
        SCNTransaction.begin()
        SCNTransaction.animationDuration = animated ? 0.22 : 0.0
        for (i, bolt) in boltNodes.enumerated() {
            let angle = CGFloat(i) / CGFloat(boltNodes.count) * .pi * 2 + .pi / 6.0
            bolt.position = SCNVector3(cos(angle) * radius, sin(angle) * radius, -0.02)
        }
        SCNTransaction.commit()
    }
}
