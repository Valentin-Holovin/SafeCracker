import AppKit
import Foundation
import SceneKit

@MainActor
final class VaultSceneController {
    enum PresentationMode: Equatable {
        case menuHero
        case gameplay
        case trophiesOpen
        case trophiesLocked
    }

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
    private let interiorGroupNode = SCNNode()
    private let lootContainerNode = SCNNode()
    private let lootTurntableNode = SCNNode()
    private let sparklesContainerNode = SCNNode()
    private let interiorLightNode = SCNNode()
    private let interiorFillLightNode = SCNNode()
    private let lampBulbNode = SCNNode()

    // References for live Chapter theme switching (shared materials/geometries for minimal draw overhead)
    private var outerFrameNode: SCNNode?
    private var doorSlabNode: SCNNode?
    private var dialOuterNode: SCNNode?
    private var hubOuterNode: SCNNode?
    private var hubBrassRimNode: SCNNode?
    private var sharedLugGeometry: SCNGeometry?
    private var sharedRivetGeometry: SCNGeometry?

    // Caches to eliminate runtime texture rasterization, GPU re-uploads & 3D mesh allocation spikes
    private var dialMaterialCache: [VaultChapter: SCNMaterial] = [:]
    private var cachedLootPrototypes: [LootItem: SCNNode] = [:]
    private var didWarmUpGPU = false

    private var currentChapter: VaultChapter?
    private var currentMode: PresentationMode = .menuHero
    private var isDoorOpen = false
    private var lootInspectYaw: CGFloat = 0.0
    private var currentDisplayedLoot: LootItem?

    private let hingeX: CGFloat = -1.62

    init() {
        setupScene()
    }

    private func setupScene() {
        scene.background.contents = NSColor.clear
        scene.lightingEnvironment.contents = LowPolyGeometry.makeStudioEnvironmentImage()
        scene.lightingEnvironment.intensity = 0.68

        setupCamera()
        setupLights()
        buildVaultFrameAndChamber()
        buildHingedDoorAndDial()
        buildSparkles()

        // Start with hidden interior culled for 0 wasted GPU cycles while door is shut
        setInteriorActive(false)
        scene.rootNode.addChildNode(vaultRootNode)
    }

    private func setupCamera() {
        let camera = SCNCamera()
        camera.fieldOfView = 35
        camera.zNear = 0.5
        camera.zFar = 24.0
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 0.02, 6.85)
        cameraNode.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(cameraNode)
    }

    private func setupLights() {
        let keyLight = SCNLight()
        keyLight.type = .directional
        keyLight.color = NSColor(red: 0.92, green: 0.95, blue: 1.0, alpha: 1.0)
        keyLight.intensity = 460
        let keyNode = SCNNode()
        keyNode.light = keyLight
        keyNode.eulerAngles = SCNVector3(-0.62, 0.52, 0)
        scene.rootNode.addChildNode(keyNode)

        let rimLight = SCNLight()
        rimLight.type = .directional
        rimLight.color = NSColor(red: 1.0, green: 0.78, blue: 0.45, alpha: 1.0)
        rimLight.intensity = 220
        let rimNode = SCNNode()
        rimNode.light = rimLight
        rimNode.eulerAngles = SCNVector3(0.55, -0.78, 0)
        scene.rootNode.addChildNode(rimNode)

        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.color = NSColor(red: 0.24, green: 0.30, blue: 0.44, alpha: 1.0)
        ambient.intensity = 135
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        let innerLight = SCNLight()
        innerLight.type = .omni
        innerLight.color = NSColor(red: 1.0, green: 0.74, blue: 0.34, alpha: 1.0)
        innerLight.intensity = 0
        innerLight.attenuationStartDistance = 0.32
        innerLight.attenuationEndDistance = 1.95
        innerLight.attenuationFalloffExponent = 2.0
        interiorLightNode.light = innerLight
        interiorLightNode.position = SCNVector3(0.06, 0.76, -0.35)
        vaultRootNode.addChildNode(interiorLightNode)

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
        let vaultBackColor = NSColor(red: 0.16, green: 0.12, blue: 0.14, alpha: 1.0)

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
        outerFrameNode = outerFrame

        // Share 1 single geometry buffer across all 8 outer armor lugs!
        let lugGeo = LowPolyGeometry.facetedDisc(
            radius: 0.105,
            depth: 0.12,
            bevel: 0.03,
            segments: 6,
            color: NSColor(red: 0.32, green: 0.37, blue: 0.48, alpha: 1.0),
            metalness: 0.76,
            roughness: 0.26
        )
        sharedLugGeometry = lugGeo
        for i in 0..<8 {
            let angle = CGFloat(i) / 8.0 * .pi * 2
            let lug = SCNNode(geometry: lugGeo)
            lug.position = SCNVector3(cos(angle) * 1.66, sin(angle) * 1.66, 0.15)
            vaultRootNode.addChildNode(lug)
        }

        // Group static interior chamber architecture so it can be culled cleanly when door is closed
        vaultRootNode.addChildNode(interiorGroupNode)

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
        interiorGroupNode.addChildNode(chamberWall)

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
        interiorGroupNode.addChildNode(innerTrim)

        // Share 1 single geometry across all 6 interior brass ribs
        let ribGeo = LowPolyGeometry.facetedIngot(
            width: 0.08,
            height: 0.10,
            depth: 0.96,
            taper: 0.82,
            color: NSColor(red: 0.42, green: 0.34, blue: 0.18, alpha: 1.0)
        )
        for i in 0..<6 {
            let angle = CGFloat(i) / 6.0 * .pi * 2 + .pi / 6.0
            let rib = SCNNode(geometry: ribGeo)
            rib.position = SCNVector3(cos(angle) * 1.26, sin(angle) * 1.26, -0.88)
            rib.eulerAngles = SCNVector3(0, 0, angle + CGFloat.pi / 2)
            interiorGroupNode.addChildNode(rib)
        }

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
        interiorGroupNode.addChildNode(lampHousing)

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
        interiorGroupNode.addChildNode(lampBulbNode)

        let backWall = SCNNode(
            geometry: LowPolyGeometry.facetedBackWall(radius: 1.34, rings: 3, sectors: 14, color: vaultBackColor)
        )
        backWall.position = SCNVector3(0, 0, -1.36)
        interiorGroupNode.addChildNode(backWall)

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
        interiorGroupNode.addChildNode(goldBase)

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
        interiorGroupNode.addChildNode(velvetCushion)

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
        interiorGroupNode.addChildNode(cushionPiping)

        lootContainerNode.position = SCNVector3(0.0, -0.08, -0.52)
        lootContainerNode.scale = SCNVector3(1.08, 1.08, 1.08)
        lootContainerNode.addChildNode(lootTurntableNode)
        interiorGroupNode.addChildNode(lootContainerNode)
        setLoot(.goldenDuck)
    }

    private func buildHingedDoorAndDial() {
        let slateSteel = NSColor(red: 0.27, green: 0.31, blue: 0.40, alpha: 1.0)
        let darkHub = NSColor(red: 0.16, green: 0.19, blue: 0.26, alpha: 1.0)
        let accentGold = NSColor(red: 0.96, green: 0.74, blue: 0.26, alpha: 1.0)

        doorPivotNode.position = SCNVector3(hingeX, 0, 0.16)
        vaultRootNode.addChildNode(doorPivotNode)

        let doorCenter = SCNNode()
        doorCenter.position = SCNVector3(-hingeX, 0, 0)
        doorPivotNode.addChildNode(doorCenter)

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
        doorSlabNode = doorSlab

        // Share 1 geometry across all 8 outer rivets
        let rivetGeo = LowPolyGeometry.facetedDisc(
            radius: 0.085,
            depth: 0.08,
            bevel: 0.025,
            segments: 6,
            color: NSColor(red: 0.36, green: 0.41, blue: 0.52, alpha: 1.0),
            metalness: 0.78,
            roughness: 0.26
        )
        sharedRivetGeometry = rivetGeo
        for i in 0..<8 {
            let angle = CGFloat(i) / 8.0 * .pi * 2 + .pi / 8.0
            let rivet = SCNNode(geometry: rivetGeo)
            rivet.position = SCNVector3(cos(angle) * 1.32, sin(angle) * 1.32, 0.15)
            doorCenter.addChildNode(rivet)
        }

        // Share 1 geometry across all 6 locking bolts
        let boltGeo = LowPolyGeometry.facetedDisc(
            radius: 0.10,
            depth: 0.42,
            bevel: 0.025,
            segments: 8,
            color: NSColor(red: 0.62, green: 0.67, blue: 0.76, alpha: 1.0),
            metalness: 0.85,
            roughness: 0.22
        )
        boltNodes.removeAll()
        for i in 0..<6 {
            let angle = CGFloat(i) / 6.0 * .pi * 2 + .pi / 6.0
            let bolt = SCNNode(geometry: boltGeo)
            bolt.eulerAngles = SCNVector3(0, CGFloat.pi / 2, angle)
            bolt.position = SCNVector3(cos(angle) * 1.44, sin(angle) * 1.44, -0.02)
            doorCenter.addChildNode(bolt)
            boltNodes.append(bolt)
        }

        glowRingNode.geometry = LowPolyGeometry.facetedRing(
            innerRadius: 1.18,
            outerRadius: 1.27,
            depth: 0.10,
            bevel: 0.025,
            segments: 16,
            color: accentGold,
            metalness: 0.6,
            roughness: 0.22,
            emission: NSColor(red: 0.36, green: 0.25, blue: 0.04, alpha: 1.0)
        )
        glowRingNode.position = SCNVector3(0, 0, 0.16)
        doorCenter.addChildNode(glowRingNode)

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

        // Share 1 geometry across all 6 back-wheel spokes
        let spokeGeo = LowPolyGeometry.facetedIngot(width: 1.32, height: 0.10, depth: 0.09, taper: 0.85, color: slateSteel)
        for i in 0..<6 {
            let spoke = SCNNode(geometry: spokeGeo)
            spoke.eulerAngles = SCNVector3(0, 0, CGFloat(i) / 6.0 * .pi)
            spoke.position = SCNVector3(0, 0, -0.25)
            doorCenter.addChildNode(spoke)
        }

        pointerNode.geometry = LowPolyGeometry.facetedPointer()
        pointerNode.position = SCNVector3(0, 1.24, 0.34)
        doorCenter.addChildNode(pointerNode)

        dialAssemblyNode.position = SCNVector3(0, 0, 0.18)
        doorCenter.addChildNode(dialAssemblyNode)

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
        dialOuterNode = dialOuter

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

        let facePlane = SCNPlane(width: 2.08, height: 2.08)
        facePlane.materials = [cachedDialMaterial(for: .classicBank)]

        dialFaceNode.geometry = facePlane
        dialFaceNode.position = SCNVector3(0, 0, 0.068)
        dialAssemblyNode.addChildNode(dialFaceNode)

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
        hubOuterNode = hubOuter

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
        hubBrassRimNode = hubBrassRim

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

        // Share 1 single octahedral geometry across all 10 sparkles (varied via node scale!)
        let sharedSparkleGeo = LowPolyGeometry.facetedSparkle(size: 0.052)

        for (idx, pos) in positions.enumerated() {
            let star = SCNNode(geometry: sharedSparkleGeo)
            let baseScale = 0.72 + CGFloat(idx % 3) * 0.28
            star.scale = SCNVector3(baseScale, baseScale, baseScale)
            star.position = pos
            let bob = SCNAction.sequence([
                SCNAction.moveBy(x: 0, y: 0.09, z: 0, duration: 1.1 + Double(idx) * 0.15),
                SCNAction.moveBy(x: 0, y: -0.09, z: 0, duration: 1.1 + Double(idx) * 0.15)
            ])
            bob.timingMode = .easeInEaseOut
            let spin = SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 2.8 + Double(idx) * 0.35)
            star.runAction(.repeatForever(bob))
            star.runAction(.repeatForever(spin))
            sparklesContainerNode.addChildNode(star)
        }
        interiorGroupNode.addChildNode(sparklesContainerNode)
    }

    // MARK: - Caches, GPU Shader Pre-Warm & Culling

    private func cachedDialMaterial(for chapter: VaultChapter) -> SCNMaterial {
        if let existing = dialMaterialCache[chapter] {
            return existing
        }
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.metalness.contents = 0.22
        mat.roughness.contents = 0.52
        mat.diffuse.mipFilter = .linear
        mat.diffuse.maxAnisotropy = 4
        mat.diffuse.contents = LowPolyGeometry.makeDialFaceImage(chapter: chapter)
        dialMaterialCache[chapter] = mat
        return mat
    }

    private func cachedLootNode(for item: LootItem) -> SCNNode {
        if let existing = cachedLootPrototypes[item] {
            return existing
        }
        let node = LowPolyGeometry.makeLootNode(for: item)
        let sway = SCNAction.sequence([
            SCNAction.rotateBy(x: 0, y: 0.36, z: 0, duration: 2.5),
            SCNAction.rotateBy(x: 0, y: -0.72, z: 0, duration: 5.0),
            SCNAction.rotateBy(x: 0, y: 0.36, z: 0, duration: 2.5)
        ])
        sway.timingMode = .easeInEaseOut
        node.runAction(.repeatForever(sway))
        cachedLootPrototypes[item] = node
        return node
    }

    /// Pre-warms Metal PBR shaders, textures, and all 4 3D loot dioramas off-frame so the very first
    /// vault door opening & chapter switches have ZERO shader compilation hitch (locked 60 FPS!).
    func prepareGPUResources(on renderer: SCNSceneRenderer, synchronous: Bool = false) {
        guard !didWarmUpGPU else { return }
        didWarmUpGPU = true

        var objectsToPrepare: [Any] = [scene, interiorGroupNode]
        for chapter in VaultChapter.allCases {
            objectsToPrepare.append(cachedDialMaterial(for: chapter))
        }
        for loot in LootItem.allCases {
            objectsToPrepare.append(cachedLootNode(for: loot))
        }

        if synchronous {
            for obj in objectsToPrepare {
                renderer.prepare(obj, shouldAbortBlock: nil)
            }
        } else {
            renderer.prepare(objectsToPrepare, completionHandler: nil)
        }
    }

    /// Culls hidden interior chamber meshes & animations while door is shut.
    /// Interior omni lights stay active at intensity = 0 so Metal keeps a single compiled shader permutation
    /// (zero 160ms shader-recompilation stall on the first vault unlock!).
    private func setInteriorActive(_ active: Bool) {
        interiorGroupNode.isHidden = !active
        interiorGroupNode.isPaused = !active
    }

    // MARK: - Zero-Overhead Direct Transform Updates (60–120 Hz Safe!)

    func updateDialAngle(_ degrees: Double) {
        let radians = CGFloat(-degrees * .pi / 180.0)
        SCNTransaction.begin()
        SCNTransaction.disableActions = true
        dialAssemblyNode.eulerAngles.z = radians
        SCNTransaction.commit()
    }

    func updateForcePressure(_ pressure: Double) {
        let clamped = max(0.0, min(1.0, pressure))
        let zOffset = 0.34 - CGFloat(clamped) * 0.065
        let scale = 1.0 - CGFloat(clamped) * 0.05
        SCNTransaction.begin()
        SCNTransaction.disableActions = true
        centerHubNode.position.z = zOffset
        centerHubNode.scale = SCNVector3(scale, scale, 1.0)
        SCNTransaction.commit()
    }

    func rotateLootTurntable(byRadians delta: CGFloat) {
        guard isDoorOpen else { return }
        lootInspectYaw += delta
        SCNTransaction.begin()
        SCNTransaction.disableActions = true
        lootTurntableNode.eulerAngles.y = lootInspectYaw
        SCNTransaction.commit()
    }

    // MARK: - Live Chapter Vault Themes & Presentation Modes

    func applyChapterTheme(_ chapter: VaultChapter) {
        guard chapter != currentChapter else { return }
        currentChapter = chapter

        let frameCol: NSColor
        let doorCol: NSColor
        let lugCol: NSColor
        let dialOuterCol: NSColor
        let hubCol: NSColor
        let accentCol: NSColor
        let accentEmit: NSColor
        let frameMetal: CGFloat
        let frameRough: CGFloat

        switch chapter {
        case .classicBank:
            frameCol = NSColor(red: 0.22, green: 0.26, blue: 0.34, alpha: 1.0)
            doorCol = NSColor(red: 0.27, green: 0.31, blue: 0.40, alpha: 1.0)
            lugCol = NSColor(red: 0.34, green: 0.39, blue: 0.50, alpha: 1.0)
            dialOuterCol = NSColor(red: 0.28, green: 0.33, blue: 0.43, alpha: 1.0)
            hubCol = NSColor(red: 0.27, green: 0.32, blue: 0.43, alpha: 1.0)
            accentCol = NSColor(red: 0.96, green: 0.74, blue: 0.26, alpha: 1.0)
            accentEmit = NSColor(red: 0.36, green: 0.25, blue: 0.04, alpha: 1.0)
            frameMetal = 0.68
            frameRough = 0.30
        case .obsidianStealth:
            frameCol = NSColor(red: 0.09, green: 0.10, blue: 0.13, alpha: 1.0)
            doorCol = NSColor(red: 0.12, green: 0.13, blue: 0.17, alpha: 1.0)
            lugCol = NSColor(red: 0.24, green: 0.27, blue: 0.34, alpha: 1.0)
            dialOuterCol = NSColor(red: 0.15, green: 0.17, blue: 0.22, alpha: 1.0)
            hubCol = NSColor(red: 0.16, green: 0.18, blue: 0.23, alpha: 1.0)
            accentCol = NSColor(red: 0.74, green: 0.80, blue: 0.90, alpha: 1.0)
            accentEmit = NSColor(red: 0.14, green: 0.18, blue: 0.24, alpha: 1.0)
            frameMetal = 0.42
            frameRough = 0.54
        case .cyberVault:
            frameCol = NSColor(red: 0.11, green: 0.15, blue: 0.22, alpha: 1.0)
            doorCol = NSColor(red: 0.14, green: 0.19, blue: 0.27, alpha: 1.0)
            lugCol = NSColor(red: 0.18, green: 0.32, blue: 0.40, alpha: 1.0)
            dialOuterCol = NSColor(red: 0.14, green: 0.21, blue: 0.30, alpha: 1.0)
            hubCol = NSColor(red: 0.14, green: 0.22, blue: 0.30, alpha: 1.0)
            accentCol = NSColor(red: 0.16, green: 0.95, blue: 0.82, alpha: 1.0)
            accentEmit = NSColor(red: 0.04, green: 0.42, blue: 0.36, alpha: 1.0)
            frameMetal = 0.76
            frameRough = 0.24
        case .royalTreasury:
            frameCol = NSColor(red: 0.64, green: 0.45, blue: 0.13, alpha: 1.0)
            doorCol = NSColor(red: 0.78, green: 0.57, blue: 0.16, alpha: 1.0)
            lugCol = NSColor(red: 0.96, green: 0.76, blue: 0.24, alpha: 1.0)
            dialOuterCol = NSColor(red: 0.88, green: 0.66, blue: 0.18, alpha: 1.0)
            hubCol = NSColor(red: 0.74, green: 0.54, blue: 0.15, alpha: 1.0)
            accentCol = NSColor(red: 1.0, green: 0.86, blue: 0.38, alpha: 1.0)
            accentEmit = NSColor(red: 0.42, green: 0.28, blue: 0.04, alpha: 1.0)
            frameMetal = 0.84
            frameRough = 0.24
        case .grandMaster:
            frameCol = NSColor(red: 0.07, green: 0.17, blue: 0.14, alpha: 1.0)
            doorCol = NSColor(red: 0.09, green: 0.22, blue: 0.17, alpha: 1.0)
            lugCol = NSColor(red: 0.96, green: 0.76, blue: 0.24, alpha: 1.0)
            dialOuterCol = NSColor(red: 0.12, green: 0.28, blue: 0.22, alpha: 1.0)
            hubCol = NSColor(red: 0.10, green: 0.24, blue: 0.19, alpha: 1.0)
            accentCol = NSColor(red: 0.20, green: 0.96, blue: 0.60, alpha: 1.0)
            accentEmit = NSColor(red: 0.06, green: 0.42, blue: 0.24, alpha: 1.0)
            frameMetal = 0.78
            frameRough = 0.24
        }

        SCNTransaction.begin()
        SCNTransaction.animationDuration = 0.22
        outerFrameNode?.geometry?.firstMaterial?.diffuse.contents = frameCol
        outerFrameNode?.geometry?.firstMaterial?.metalness.contents = frameMetal
        outerFrameNode?.geometry?.firstMaterial?.roughness.contents = frameRough
        doorSlabNode?.geometry?.firstMaterial?.diffuse.contents = doorCol
        doorSlabNode?.geometry?.firstMaterial?.metalness.contents = frameMetal
        doorSlabNode?.geometry?.firstMaterial?.roughness.contents = frameRough
        dialOuterNode?.geometry?.firstMaterial?.diffuse.contents = dialOuterCol
        hubOuterNode?.geometry?.firstMaterial?.diffuse.contents = hubCol
        sharedLugGeometry?.firstMaterial?.diffuse.contents = lugCol
        sharedRivetGeometry?.firstMaterial?.diffuse.contents = lugCol
        glowRingNode.geometry?.firstMaterial?.diffuse.contents = accentCol
        glowRingNode.geometry?.firstMaterial?.emission.contents = accentEmit
        hubBrassRimNode?.geometry?.firstMaterial?.diffuse.contents = accentCol
        dialFaceNode.geometry?.materials = [cachedDialMaterial(for: chapter)]
        SCNTransaction.commit()
    }

    func setPresentationMode(_ mode: PresentationMode, animated: Bool = true) {
        currentMode = mode
        vaultRootNode.removeAction(forKey: "menuIdleSway")

        switch mode {
        case .menuHero:
            setDoorOpen(false, animated: animated)
            SCNTransaction.begin()
            SCNTransaction.animationDuration = animated ? 0.55 : 0.0
            SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            vaultRootNode.eulerAngles = SCNVector3(0.08, -0.34, 0.0)
            cameraNode.position = SCNVector3(0, 0.02, 7.15)
            SCNTransaction.commit()

            let sway = SCNAction.sequence([
                SCNAction.rotateTo(x: 0.11, y: -0.24, z: 0, duration: 2.8),
                SCNAction.rotateTo(x: 0.06, y: -0.42, z: 0, duration: 2.8)
            ])
            sway.timingMode = .easeInEaseOut
            vaultRootNode.runAction(.repeatForever(sway), forKey: "menuIdleSway")

        case .gameplay:
            SCNTransaction.begin()
            SCNTransaction.animationDuration = animated ? 0.45 : 0.0
            SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            vaultRootNode.eulerAngles = SCNVector3(0, 0, 0)
            if !isDoorOpen {
                cameraNode.position = SCNVector3(0, 0.02, 6.85)
            }
            SCNTransaction.commit()

        case .trophiesOpen:
            SCNTransaction.begin()
            SCNTransaction.animationDuration = animated ? 0.40 : 0.0
            vaultRootNode.eulerAngles = SCNVector3(0, 0, 0)
            SCNTransaction.commit()
            setDoorOpen(true, animated: animated)

        case .trophiesLocked:
            setDoorOpen(false, animated: animated)
            SCNTransaction.begin()
            SCNTransaction.animationDuration = animated ? 0.40 : 0.0
            vaultRootNode.eulerAngles = SCNVector3(0.05, -0.18, 0)
            cameraNode.position = SCNVector3(0, 0.02, 7.10)
            SCNTransaction.commit()
        }
    }

    func updateBezelFeedback(_ flash: FeedbackFlash) {
        guard let mat = glowRingNode.geometry?.firstMaterial else { return }
        let chapter = currentChapter ?? .classicBank
        let defaultEmit: NSColor
        switch chapter {
        case .classicBank: defaultEmit = NSColor(red: 0.36, green: 0.25, blue: 0.04, alpha: 1.0)
        case .obsidianStealth: defaultEmit = NSColor(red: 0.14, green: 0.18, blue: 0.24, alpha: 1.0)
        case .cyberVault: defaultEmit = NSColor(red: 0.04, green: 0.42, blue: 0.36, alpha: 1.0)
        case .royalTreasury: defaultEmit = NSColor(red: 0.42, green: 0.28, blue: 0.04, alpha: 1.0)
        case .grandMaster: defaultEmit = NSColor(red: 0.06, green: 0.42, blue: 0.24, alpha: 1.0)
        }
        let emission: NSColor
        switch flash {
        case .lockSuccess:
            emission = NSColor(red: 0.12, green: 0.95, blue: 0.52, alpha: 1.0)
        case .wrongAttempt:
            emission = NSColor(red: 1.0, green: 0.16, blue: 0.18, alpha: 1.0)
        case .none:
            emission = defaultEmit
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

        if currentDisplayedLoot == item && !animatedSwap {
            return
        }
        currentDisplayedLoot = item

        lootTurntableNode.childNodes.forEach { $0.removeFromParentNode() }
        let node = cachedLootNode(for: item)
        if animatedSwap {
            node.scale = SCNVector3(0.75, 0.75, 0.75)
            node.opacity = 0.0
            lootTurntableNode.addChildNode(node)
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.24
            SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeOut)
            node.scale = SCNVector3(1.0, 1.0, 1.0)
            node.opacity = 1.0
            SCNTransaction.commit()
        } else {
            node.scale = SCNVector3(1.0, 1.0, 1.0)
            node.opacity = 1.0
            lootTurntableNode.addChildNode(node)
        }
    }

    func setDoorOpen(_ open: Bool, animated: Bool = true) {
        guard open != isDoorOpen || !animated else { return }
        isDoorOpen = open

        if !animated {
            setInteriorActive(open)
            doorPivotNode.eulerAngles.y = open ? -1.78 : 0.0
            cameraNode.position = open ? SCNVector3(-0.62, 0.06, 7.85) : SCNVector3(0, 0.02, 6.85)
            interiorLightNode.light?.intensity = open ? 98 : 0
            interiorFillLightNode.light?.intensity = open ? 38 : 0
            lampBulbNode.opacity = open ? 1.0 : 0.0
            sparklesContainerNode.opacity = open ? 1.0 : 0.0
            positionBolts(retracted: open, animated: false)
            return
        }

        if open {
            // Uncull interior cleanly right before the door starts swinging open
            setInteriorActive(true)
            positionBolts(retracted: true, animated: true)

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
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.45
            SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            doorPivotNode.eulerAngles.y = 0.0
            cameraNode.position = SCNVector3(0, 0.02, 6.85)
            interiorLightNode.light?.intensity = 0
            interiorFillLightNode.light?.intensity = 0
            lampBulbNode.opacity = 0.0
            sparklesContainerNode.opacity = 0.0
            SCNTransaction.commit()

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) { [weak self] in
                guard let self, !self.isDoorOpen else { return }
                self.positionBolts(retracted: false, animated: true)
            }
            // Cull hidden interior once the door is completely shut!
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.48) { [weak self] in
                guard let self, !self.isDoorOpen else { return }
                self.setInteriorActive(false)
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
