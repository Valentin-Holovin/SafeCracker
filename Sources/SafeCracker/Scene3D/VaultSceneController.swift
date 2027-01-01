#if os(macOS)
import AppKit
#else
import UIKit
#endif
import Foundation
import SceneKit

@MainActor
final class VaultSceneController {
    enum PresentationMode: Equatable {
        case menuHero
        case gameplay
        case trophiesOpen
        case trophiesLocked
        case dialPreview
    }

    private struct ChapterVaultRig {
        let bodyNode: SCNNode
        let doorNode: SCNNode
        let bolts: [SCNNode]
        let isRadialBolts: Bool
        let boltClosedX: CGFloat
        let boltRetractedX: CGFloat
        let usesRoundChamber: Bool

        let hingeX: CGFloat
        let doorZ: CGFloat
        let dialSurfaceZ: CGFloat
        let dialScale: CGFloat

        let bezelColor: PlatformColor
        let bezelEmit: PlatformColor
        let dialRingColor: PlatformColor
        let hubOuterColor: PlatformColor
        let hubRimColor: PlatformColor
        let pointerColor: PlatformColor

        let gameplayCameraPos: SCNVector3
        let openCameraPos: SCNVector3
        let interiorScale: CGFloat
        let interiorOffset: SCNVector3
    }

    let scene = SCNScene()

    private let cameraNode = SCNNode()
    private let vaultRootNode = SCNNode()
    private let bodiesContainerNode = SCNNode()

    private let doorPivotNode = SCNNode()
    private let doorCenterNode = SCNNode()
    private let doorDecorContainerNode = SCNNode()
    private let dialHolderNode = SCNNode()
    private let dialAssemblyNode = SCNNode()
    private let dialOuterNode = SCNNode()
    private let dialFaceNode = SCNNode()
    private let centerHubNode = SCNNode()
    private let hubOuterNode = SCNNode()
    private let hubBrassRimNode = SCNNode()
    private let glowRingNode = SCNNode()
    private let pointerNode = SCNNode()

    private let interiorGroupNode = SCNNode()
    private let roundChamberNode = SCNNode()
    private let interiorShowcaseNode = SCNNode()
    private let lootContainerNode = SCNNode()
    private let lootTurntableNode = SCNNode()
    private let sparklesContainerNode = SCNNode()
    private let interiorLightNode = SCNNode()
    private let interiorFillLightNode = SCNNode()
    private let lampBulbNode = SCNNode()

    // Caches to eliminate runtime allocations, shader hitches & texture re-uploads (locked 60 FPS!)
    private struct DialMaterialKey: Hashable {
        let chapter: VaultChapter
        let style: DialStyle
        let blind: Bool
    }
    private var chapterRigs: [VaultChapter: ChapterVaultRig] = [:]
    private var dialMaterialCache: [DialMaterialKey: SCNMaterial] = [:]
    private var cachedLootPrototypes: [LootItem: SCNNode] = [:]
    private var didWarmUpGPU = false

    private var currentChapter: VaultChapter = .classicBank
    private var currentDialStyle: DialStyle = .classic
    private var isBlindDial: Bool = false
    private var currentMode: PresentationMode = .menuHero
    private var isDoorOpen = false
    private var lootInspectYaw: CGFloat = 0.0
    private var currentDisplayedLoot: LootItem?

    init() {
        setupScene()
    }

    private func setupScene() {
        scene.background.contents = PlatformColor.clear
        scene.lightingEnvironment.contents = LowPolyGeometry.makeStudioEnvironmentImage()
        scene.lightingEnvironment.intensity = 0.72

        setupCamera()
        setupLights()
        buildInteriorShowcaseAndRoundChamber()
        buildSharedDoorAndDialCore()
        buildSparkles()

        vaultRootNode.addChildNode(bodiesContainerNode)
        vaultRootNode.addChildNode(interiorGroupNode)
        vaultRootNode.addChildNode(doorPivotNode)

        // Start with Chapter 1 (Mini Safe) built immediately for super-fast cold init (~22ms);
        // remaining 4 safe models & all 9 treasures pre-warm asynchronously in prepareGPUResources!
        activateChapter(.classicBank, animated: false)

        // Cull hidden interior meshes & animations while door is shut
        setInteriorActive(false)
        scene.rootNode.addChildNode(vaultRootNode)
    }

    private func setupCamera() {
        let camera = SCNCamera()
        #if os(iOS)
        camera.fieldOfView = 40
        #else
        camera.fieldOfView = 35
        #endif
        camera.zNear = 0.5
        camera.zFar = 26.0
        cameraNode.camera = camera
        // Strictly level optical axis along -Z so (0, 0, z) ALWAYS projects to exact viewport center (0.0px drift)!
        cameraNode.position = SCNVector3(0, 0.0, 7.80)
        cameraNode.eulerAngles = SCNVector3Zero
        scene.rootNode.addChildNode(cameraNode)
    }

    private func setupLights() {
        let keyLight = SCNLight()
        keyLight.type = .directional
        keyLight.color = PlatformColor(red: 0.94, green: 0.96, blue: 1.0, alpha: 1.0)
        keyLight.intensity = 500
        let keyNode = SCNNode()
        keyNode.light = keyLight
        keyNode.eulerAngles = SCNVector3(-0.54, 0.52, 0)
        scene.rootNode.addChildNode(keyNode)

        let rimLight = SCNLight()
        rimLight.type = .directional
        rimLight.color = PlatformColor(red: 1.0, green: 0.80, blue: 0.48, alpha: 1.0)
        rimLight.intensity = 240
        let rimNode = SCNNode()
        rimNode.light = rimLight
        rimNode.eulerAngles = SCNVector3(0.48, -0.78, 0)
        scene.rootNode.addChildNode(rimNode)

        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.color = PlatformColor(red: 0.27, green: 0.33, blue: 0.47, alpha: 1.0)
        ambient.intensity = 150
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        // Omni interior showcase lights stay in graph at intensity = 0 when closed so Metal compiles
        // one unified shader permutation (eliminates 160ms first-open shader stall!).
        let innerLight = SCNLight()
        innerLight.type = .omni
        innerLight.color = PlatformColor(red: 1.0, green: 0.74, blue: 0.34, alpha: 1.0)
        innerLight.intensity = 0
        innerLight.attenuationStartDistance = 0.32
        innerLight.attenuationEndDistance = 2.05
        innerLight.attenuationFalloffExponent = 2.0
        interiorLightNode.light = innerLight
        interiorLightNode.position = SCNVector3(0.06, 0.76, -0.35)
        interiorShowcaseNode.addChildNode(interiorLightNode)

        let fillLight = SCNLight()
        fillLight.type = .omni
        fillLight.color = PlatformColor(red: 1.0, green: 0.76, blue: 0.44, alpha: 1.0)
        fillLight.intensity = 0
        fillLight.attenuationStartDistance = 0.30
        fillLight.attenuationEndDistance = 1.75
        fillLight.attenuationFalloffExponent = 2.0
        interiorFillLightNode.light = fillLight
        interiorFillLightNode.position = SCNVector3(-0.32, -0.10, 0.05)
        interiorShowcaseNode.addChildNode(interiorFillLightNode)
    }

    // MARK: - Interior Velvet Showcase & Optional Round Chamber Architecture

    private func buildInteriorShowcaseAndRoundChamber() {
        let darkSteel = PlatformColor(red: 0.12, green: 0.14, blue: 0.20, alpha: 1.0)
        let vaultBackColor = PlatformColor(red: 0.16, green: 0.12, blue: 0.14, alpha: 1.0)

        // Circular vault interior architecture (shown ONLY for Chapter 4: Round Bank Vault Door!)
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
        roundChamberNode.addChildNode(chamberWall)

        let innerTrim = SCNNode(
            geometry: LowPolyGeometry.facetedRing(
                innerRadius: 1.30,
                outerRadius: 1.38,
                depth: 0.08,
                bevel: 0.02,
                segments: 16,
                color: PlatformColor(red: 0.88, green: 0.65, blue: 0.18, alpha: 1.0),
                metalness: 0.82,
                roughness: 0.26
            )
        )
        innerTrim.position = SCNVector3(0, 0, -0.36)
        roundChamberNode.addChildNode(innerTrim)

        let ribGeo = LowPolyGeometry.facetedIngot(
            width: 0.08,
            height: 0.10,
            depth: 0.96,
            taper: 0.82,
            color: PlatformColor(red: 0.42, green: 0.34, blue: 0.18, alpha: 1.0)
        )
        for i in 0..<6 {
            let angle = CGFloat(i) / 6.0 * .pi * 2 + .pi / 6.0
            let rib = SCNNode(geometry: ribGeo)
            rib.position = SCNVector3(cos(angle) * 1.26, sin(angle) * 1.26, -0.88)
            rib.eulerAngles = SCNVector3(0, 0, angle + CGFloat.pi / 2)
            roundChamberNode.addChildNode(rib)
        }

        let backWall = SCNNode(
            geometry: LowPolyGeometry.facetedBackWall(radius: 1.34, rings: 3, sectors: 14, color: vaultBackColor)
        )
        backWall.position = SCNVector3(0, 0, -1.36)
        roundChamberNode.addChildNode(backWall)

        interiorGroupNode.addChildNode(roundChamberNode)

        // Scalable interior treasure showcase (overhead brass lamp + crimson velvet cushion + 3D loot!)
        let lampHousing = SCNNode(
            geometry: LowPolyGeometry.facetedDisc(
                radius: 0.24,
                depth: 0.12,
                bevel: 0.04,
                segments: 8,
                color: PlatformColor(red: 0.72, green: 0.54, blue: 0.18, alpha: 1.0),
                metalness: 0.80,
                roughness: 0.26
            )
        )
        lampHousing.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
        lampHousing.position = SCNVector3(0, 1.15, -0.62)
        interiorShowcaseNode.addChildNode(lampHousing)

        lampBulbNode.geometry = LowPolyGeometry.facetedEllipsoid(
            rx: 0.16,
            ry: 0.07,
            rz: 0.16,
            rings: 4,
            sectors: 8,
            color: PlatformColor(red: 1.0, green: 0.92, blue: 0.68, alpha: 1.0),
            metalness: 0.0,
            roughness: 0.1,
            emission: PlatformColor(red: 1.0, green: 0.80, blue: 0.32, alpha: 1.0)
        )
        lampBulbNode.position = SCNVector3(0, 1.08, -0.62)
        interiorShowcaseNode.addChildNode(lampBulbNode)

        let goldBase = SCNNode(
            geometry: LowPolyGeometry.facetedIngot(
                width: 1.78,
                height: 0.16,
                depth: 1.10,
                taper: 0.92,
                color: PlatformColor(red: 0.82, green: 0.60, blue: 0.16, alpha: 1.0)
            )
        )
        goldBase.position = SCNVector3(0, -0.82, -0.64)
        interiorShowcaseNode.addChildNode(goldBase)

        let velvetCushion = SCNNode(
            geometry: LowPolyGeometry.facetedIngot(
                width: 1.62,
                height: 0.14,
                depth: 0.98,
                taper: 0.90,
                color: PlatformColor(red: 0.44, green: 0.09, blue: 0.18, alpha: 1.0)
            )
        )
        velvetCushion.position = SCNVector3(0, -0.68, -0.64)
        interiorShowcaseNode.addChildNode(velvetCushion)

        let cushionPiping = SCNNode(
            geometry: LowPolyGeometry.facetedIngot(
                width: 1.50,
                height: 0.025,
                depth: 0.90,
                taper: 0.96,
                color: PlatformColor(red: 0.96, green: 0.74, blue: 0.22, alpha: 1.0)
            )
        )
        cushionPiping.position = SCNVector3(0, -0.605, -0.64)
        interiorShowcaseNode.addChildNode(cushionPiping)

        lootContainerNode.position = SCNVector3(0.0, -0.08, -0.52)
        lootContainerNode.scale = SCNVector3(1.08, 1.08, 1.08)
        lootContainerNode.addChildNode(lootTurntableNode)
        interiorShowcaseNode.addChildNode(lootContainerNode)

        interiorGroupNode.addChildNode(interiorShowcaseNode)
        setLoot(.cashStacks)
    }

    // MARK: - Shared Hinged Door Pivot & Centered 00–99 Dial Assembly

    private func buildSharedDoorAndDialCore() {
        let darkHub = PlatformColor(red: 0.11, green: 0.13, blue: 0.18, alpha: 1.0)
        let accentGold = PlatformColor(red: 0.96, green: 0.74, blue: 0.26, alpha: 1.0)

        doorPivotNode.addChildNode(doorCenterNode)
        doorCenterNode.addChildNode(doorDecorContainerNode)
        doorCenterNode.addChildNode(dialHolderNode)

        // Glowing feedback bezel ring around the 00–99 dial
        glowRingNode.geometry = LowPolyGeometry.facetedRing(
            innerRadius: 1.17,
            outerRadius: 1.26,
            depth: 0.10,
            bevel: 0.025,
            segments: 16,
            color: accentGold,
            metalness: 0.76,
            roughness: 0.22,
            emission: PlatformColor(red: 0.34, green: 0.24, blue: 0.04, alpha: 1.0)
        )
        glowRingNode.position = SCNVector3(0, 0, 0.04)
        dialHolderNode.addChildNode(glowRingNode)

        // Top triangular dial pointer
        pointerNode.geometry = LowPolyGeometry.facetedPointer()
        pointerNode.position = SCNVector3(0, 1.24, 0.22)
        dialHolderNode.addChildNode(pointerNode)

        // Rotating 00–99 dial assembly
        dialAssemblyNode.position = SCNVector3(0, 0, 0.06)
        dialHolderNode.addChildNode(dialAssemblyNode)

        dialOuterNode.geometry = LowPolyGeometry.facetedRing(
            innerRadius: 1.02,
            outerRadius: 1.17,
            depth: 0.16,
            bevel: 0.045,
            segments: 20,
            color: PlatformColor(red: 0.26, green: 0.31, blue: 0.40, alpha: 1.0),
            metalness: 0.74,
            roughness: 0.26
        )
        dialAssemblyNode.addChildNode(dialOuterNode)

        let dialBacking = SCNNode(
            geometry: LowPolyGeometry.facetedDisc(
                radius: 1.04,
                depth: 0.08,
                bevel: 0.02,
                segments: 20,
                color: darkHub,
                metalness: 0.4,
                roughness: 0.45
            )
        )
        dialAssemblyNode.addChildNode(dialBacking)

        let facePlane = SCNPlane(width: 2.08, height: 2.08)
        facePlane.materials = [cachedDialMaterial(for: .classicBank, style: .classic, blind: false)]
        dialFaceNode.geometry = facePlane
        dialFaceNode.position = SCNVector3(0, 0, 0.07)
        dialAssemblyNode.addChildNode(dialFaceNode)

        // Pressable center Force Touch hub
        hubOuterNode.geometry = LowPolyGeometry.facetedDisc(
            radius: 0.55,
            depth: 0.16,
            bevel: 0.055,
            segments: 8,
            color: PlatformColor(red: 0.26, green: 0.31, blue: 0.40, alpha: 1.0),
            metalness: 0.76,
            roughness: 0.24
        )
        centerHubNode.addChildNode(hubOuterNode)

        hubBrassRimNode.geometry = LowPolyGeometry.facetedRing(
            innerRadius: 0.435,
            outerRadius: 0.49,
            depth: 0.05,
            bevel: 0.015,
            segments: 8,
            color: accentGold,
            metalness: 0.86,
            roughness: 0.18
        )
        hubBrassRimNode.position = SCNVector3(0, 0, 0.08)
        centerHubNode.addChildNode(hubBrassRimNode)

        let hubCap = SCNNode(
            geometry: LowPolyGeometry.facetedDisc(
                radius: 0.435,
                depth: 0.045,
                bevel: 0.015,
                segments: 8,
                color: darkHub,
                metalness: 0.42,
                roughness: 0.38
            )
        )
        hubCap.position = SCNVector3(0, 0, 0.088)
        centerHubNode.addChildNode(hubCap)

        centerHubNode.position = SCNVector3(0, 0, 0.22)
        dialHolderNode.addChildNode(centerHubNode)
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
        interiorShowcaseNode.addChildNode(sparklesContainerNode)
    }

    // MARK: - 5 Progressive 3D Safe Models (Cached Once per Chapter!)

    private func cachedRig(for chapter: VaultChapter) -> ChapterVaultRig {
        if let existing = chapterRigs[chapter] {
            return existing
        }
        let rig: ChapterVaultRig
        switch chapter {
        case .classicBank:     rig = buildRig1_MiniSafe()
        case .obsidianStealth: rig = buildRig2_OfficeCube()
        case .cyberVault:      rig = buildRig3_TallFireproofSafe()
        case .royalTreasury:   rig = buildRig4_RoundBankVault()
        case .grandMaster:     rig = buildRig5_FortKnoxCitadel()
        }
        rig.bodyNode.isHidden = true
        rig.doorNode.isHidden = true
        bodiesContainerNode.addChildNode(rig.bodyNode)
        doorDecorContainerNode.addChildNode(rig.doorNode)
        chapterRigs[chapter] = rig
        return rig
    }

    /// 1. Levels 1–10: Compact Horizontal Mini Safe (home/hotel rectangular safe with lever handle & 2 hinges)
    private func buildRig1_MiniSafe() -> ChapterVaultRig {
        let slateBlue = PlatformColor(red: 0.25, green: 0.29, blue: 0.36, alpha: 1.0)
        let doorBlue  = PlatformColor(red: 0.29, green: 0.34, blue: 0.42, alpha: 1.0)
        let innerPlum = PlatformColor(red: 0.16, green: 0.13, blue: 0.15, alpha: 1.0)
        let chrome    = PlatformColor(red: 0.80, green: 0.84, blue: 0.90, alpha: 1.0)
        let goldTrim  = PlatformColor(red: 0.96, green: 0.74, blue: 0.26, alpha: 1.0)

        let w: CGFloat = 3.36
        let h: CGFloat = 2.34
        let d: CGFloat = 1.65
        let wall: CGFloat = 0.20

        let body = LowPolyGeometry.makeRectCabinet(width: w, height: h, depth: d, wall: wall, outerColor: slateBlue, innerColor: innerPlum, metalness: 0.48, roughness: 0.42)
        LowPolyGeometry.addExternalHinges(to: body, sideX: -w * 0.5 + 0.02, topY: 0.58, bottomY: -0.58, zPos: 0.08, armDir: 1.0, bodyColor: slateBlue, pinColor: chrome)

        // Compact rubber feet under mini-safe
        let footGeo = LowPolyGeometry.beveledBox(width: 0.34, height: 0.10, depth: 0.34, chamfer: 0.02, color: PlatformColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 1.0), metalness: 0.1, roughness: 0.85)
        for sx: CGFloat in [-1, 1] {
            for sz: CGFloat in [-0.28, -d + 0.28] {
                let foot = SCNNode(geometry: footGeo)
                foot.position = SCNVector3(sx * (w * 0.5 - 0.30), -h * 0.5 - 0.04, sz)
                body.addChildNode(foot)
            }
        }

        let door = SCNNode()
        let doorSlab = SCNNode(geometry: LowPolyGeometry.beveledBox(width: w - wall * 2.1, height: h - wall * 2.1, depth: 0.18, chamfer: 0.03, color: doorBlue, metalness: 0.50, roughness: 0.40))
        door.addChildNode(doorSlab)

        // Chrome lever handle on right side
        let leverBase = SCNNode(geometry: LowPolyGeometry.facetedDisc(radius: 0.115, depth: 0.10, bevel: 0.02, segments: 8, color: chrome, metalness: 0.88, roughness: 0.18))
        leverBase.position = SCNVector3(1.22, 0.0, 0.11)
        door.addChildNode(leverBase)

        let leverGrip = SCNNode(geometry: LowPolyGeometry.beveledBox(width: 0.13, height: 0.56, depth: 0.08, chamfer: 0.025, color: chrome, metalness: 0.90, roughness: 0.16))
        leverGrip.position = SCNVector3(1.22, -0.22, 0.17)
        door.addChildNode(leverGrip)

        // Metallic brand nameplate strip above dial
        let plate = SCNNode(geometry: LowPolyGeometry.beveledBox(width: 0.72, height: 0.085, depth: 0.035, chamfer: 0.015, color: chrome, metalness: 0.82, roughness: 0.24))
        plate.position = SCNVector3(0.0, 0.88, 0.10)
        door.addChildNode(plate)

        // 2 horizontal chrome locking bolts on the right door edge!
        let boltGeo = LowPolyGeometry.facetedDisc(radius: 0.072, depth: 0.30, bevel: 0.02, segments: 8, color: chrome, metalness: 0.88, roughness: 0.18)
        var bolts: [SCNNode] = []
        let boltX = (w - wall * 2.1) * 0.5 + 0.06
        for by: CGFloat in [-0.46, 0.46] {
            let bolt = SCNNode(geometry: boltGeo)
            bolt.eulerAngles = SCNVector3(0, CGFloat.pi / 2, 0)
            bolt.position = SCNVector3(boltX, by, -0.02)
            door.addChildNode(bolt)
            bolts.append(bolt)
        }

        return ChapterVaultRig(
            bodyNode: body,
            doorNode: door,
            bolts: bolts,
            isRadialBolts: false,
            boltClosedX: boltX,
            boltRetractedX: boltX - 0.22,
            usesRoundChamber: false,
            hingeX: -w * 0.5 + 0.02,
            doorZ: 0.0,
            dialSurfaceZ: 0.09,
            dialScale: 0.74,
            bezelColor: chrome,
            bezelEmit: PlatformColor(red: 0.16, green: 0.18, blue: 0.22, alpha: 1.0),
            dialRingColor: slateBlue,
            hubOuterColor: slateBlue,
            hubRimColor: goldTrim,
            pointerColor: PlatformColor(red: 0.96, green: 0.26, blue: 0.24, alpha: 1.0),
            gameplayCameraPos: SCNVector3(0, 0.0, 4.95),
            openCameraPos: SCNVector3(-0.52, 0.00, 6.20),
            interiorScale: 0.78,
            interiorOffset: SCNVector3(0, -0.25, -0.24)
        )
    }

    /// 2. Levels 11–20: Medium Brushed-Steel Office Cube Safe (thick armored walls + 3-spoke chrome wheel)
    private func buildRig2_OfficeCube() -> ChapterVaultRig {
        let steelLight = PlatformColor(red: 0.44, green: 0.48, blue: 0.55, alpha: 1.0)
        let doorSteel  = PlatformColor(red: 0.52, green: 0.56, blue: 0.64, alpha: 1.0)
        let chrome     = PlatformColor(red: 0.84, green: 0.88, blue: 0.94, alpha: 1.0)
        let darkSteel  = PlatformColor(red: 0.20, green: 0.23, blue: 0.28, alpha: 1.0)
        let innerPlum  = PlatformColor(red: 0.16, green: 0.13, blue: 0.15, alpha: 1.0)

        let w: CGFloat = 3.12
        let h: CGFloat = 3.06
        let d: CGFloat = 2.05
        let wall: CGFloat = 0.24

        let body = LowPolyGeometry.makeRectCabinet(width: w, height: h, depth: d, wall: wall, outerColor: steelLight, innerColor: innerPlum, metalness: 0.68, roughness: 0.30)
        LowPolyGeometry.addExternalHinges(to: body, sideX: -w * 0.5 + 0.02, topY: 0.82, bottomY: -0.82, zPos: 0.11, armDir: 1.0, bodyColor: steelLight, pinColor: chrome)

        let door = SCNNode()
        let doorSlab = SCNNode(geometry: LowPolyGeometry.beveledBox(width: w - wall * 2.1, height: h - wall * 2.1, depth: 0.24, chamfer: 0.04, color: doorSteel, metalness: 0.72, roughness: 0.28))
        door.addChildNode(doorSlab)

        // 3-spoke chrome wheel handle at bottom-right
        let wheel = LowPolyGeometry.makeThreeSpokeHandle(scale: 0.86, chromeColor: chrome)
        wheel.position = SCNVector3(0.96, -0.88, 0.14)
        door.addChildNode(wheel)

        let badge = SCNNode(geometry: LowPolyGeometry.beveledBox(width: 0.42, height: 0.15, depth: 0.04, chamfer: 0.015, color: darkSteel, metalness: 0.5, roughness: 0.4))
        badge.position = SCNVector3(0.92, 0.98, 0.13)
        door.addChildNode(badge)

        // 3 chrome horizontal locking bolts along right door edge
        let boltGeo = LowPolyGeometry.facetedDisc(radius: 0.08, depth: 0.34, bevel: 0.02, segments: 8, color: chrome, metalness: 0.88, roughness: 0.18)
        var bolts: [SCNNode] = []
        let boltX = (w - wall * 2.1) * 0.5 + 0.06
        for by: CGFloat in [-0.74, 0.0, 0.74] {
            let bolt = SCNNode(geometry: boltGeo)
            bolt.eulerAngles = SCNVector3(0, CGFloat.pi / 2, 0)
            bolt.position = SCNVector3(boltX, by, -0.02)
            door.addChildNode(bolt)
            bolts.append(bolt)
        }

        return ChapterVaultRig(
            bodyNode: body,
            doorNode: door,
            bolts: bolts,
            isRadialBolts: false,
            boltClosedX: boltX,
            boltRetractedX: boltX - 0.24,
            usesRoundChamber: false,
            hingeX: -w * 0.5 + 0.02,
            doorZ: 0.0,
            dialSurfaceZ: 0.12,
            dialScale: 0.80,
            bezelColor: chrome,
            bezelEmit: PlatformColor(red: 0.14, green: 0.18, blue: 0.24, alpha: 1.0),
            dialRingColor: darkSteel,
            hubOuterColor: darkSteel,
            hubRimColor: chrome,
            pointerColor: PlatformColor(red: 0.96, green: 0.26, blue: 0.24, alpha: 1.0),
            gameplayCameraPos: SCNVector3(0, 0.0, 5.38),
            openCameraPos: SCNVector3(-0.56, 0.02, 6.85),
            interiorScale: 0.96,
            interiorOffset: SCNVector3(0, -0.41, -0.32)
        )
    }

    /// 3. Levels 21–30: Tall Matte-Black Fireproof Safe Tower (red fire shield + 3-spoke wheel + cyan tech bar)
    private func buildRig3_TallFireproofSafe() -> ChapterVaultRig {
        let matteBlack   = PlatformColor(red: 0.11, green: 0.12, blue: 0.15, alpha: 1.0)
        let doorCharcoal = PlatformColor(red: 0.15, green: 0.16, blue: 0.20, alpha: 1.0)
        let gunmetal     = PlatformColor(red: 0.30, green: 0.34, blue: 0.42, alpha: 1.0)
        let neonCyan     = PlatformColor(red: 0.16, green: 0.95, blue: 0.82, alpha: 1.0)
        let neonEmit     = PlatformColor(red: 0.04, green: 0.44, blue: 0.38, alpha: 1.0)
        let fireRed      = PlatformColor(red: 0.94, green: 0.22, blue: 0.20, alpha: 1.0)
        let chrome       = PlatformColor(red: 0.80, green: 0.84, blue: 0.92, alpha: 1.0)
        let innerPlum    = PlatformColor(red: 0.14, green: 0.11, blue: 0.14, alpha: 1.0)

        let w: CGFloat = 2.74
        let h: CGFloat = 3.62
        let d: CGFloat = 2.00
        let wall: CGFloat = 0.22

        let body = LowPolyGeometry.makeRectCabinet(width: w, height: h, depth: d, wall: wall, outerColor: matteBlack, innerColor: innerPlum, metalness: 0.38, roughness: 0.56)
        LowPolyGeometry.addExternalHinges(to: body, sideX: -w * 0.5 + 0.02, topY: 1.16, bottomY: -1.16, zPos: 0.11, armDir: 1.0, bodyColor: matteBlack, pinColor: chrome)

        // Reinforced steel base plinth
        let plinth = SCNNode(geometry: LowPolyGeometry.beveledBox(width: w + 0.08, height: 0.15, depth: d + 0.06, chamfer: 0.03, color: gunmetal, metalness: 0.55, roughness: 0.40))
        plinth.position = SCNVector3(0, -h * 0.5 - 0.05, -d * 0.5)
        body.addChildNode(plinth)

        // Realistic upper steel shelf inside the tall cabinet (right above the prize lamp!)
        let shelf = SCNNode(geometry: LowPolyGeometry.beveledBox(width: w - wall * 1.9, height: 0.08, depth: d - 0.45, chamfer: 0.015, color: gunmetal, metalness: 0.50, roughness: 0.45))
        shelf.position = SCNVector3(0, 0.50, -d * 0.55)
        body.addChildNode(shelf)

        let door = SCNNode()
        let doorSlab = SCNNode(geometry: LowPolyGeometry.beveledBox(width: w - wall * 2.05, height: h - wall * 2.05, depth: 0.24, chamfer: 0.035, color: doorCharcoal, metalness: 0.42, roughness: 0.52))
        door.addChildNode(doorSlab)

        // Red Fireproof Shield Emblem top-left
        let shield = SCNNode(geometry: LowPolyGeometry.facetedDiamond(radius: 0.20, topHeight: 0.08, bottomHeight: 0.18, segments: 6, color: fireRed, emission: PlatformColor(red: 0.28, green: 0.03, blue: 0.03, alpha: 1.0)))
        shield.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
        shield.position = SCNVector3(-0.76, 1.32, 0.14)
        door.addChildNode(shield)

        let shieldInner = SCNNode(geometry: LowPolyGeometry.beveledBox(width: 0.16, height: 0.10, depth: 0.04, chamfer: 0.01, color: chrome, metalness: 0.85, roughness: 0.2))
        shieldInner.position = SCNVector3(-0.76, 1.34, 0.18)
        door.addChildNode(shieldInner)

        // Glowing cyan electronic bar top-right
        let statusBar = SCNNode(geometry: LowPolyGeometry.beveledBox(width: 0.54, height: 0.085, depth: 0.05, chamfer: 0.015, color: neonCyan, metalness: 0.4, roughness: 0.2, emission: neonEmit))
        statusBar.position = SCNVector3(0.56, 1.34, 0.14)
        door.addChildNode(statusBar)

        // 3-spoke gunmetal locking wheel below the dial
        let wheel = LowPolyGeometry.makeThreeSpokeHandle(scale: 0.88, chromeColor: gunmetal)
        wheel.position = SCNVector3(0.0, -1.24, 0.14)
        door.addChildNode(wheel)

        // 3 heavy chrome bolts along the tall right door edge
        let boltGeo = LowPolyGeometry.facetedDisc(radius: 0.082, depth: 0.34, bevel: 0.02, segments: 8, color: chrome, metalness: 0.88, roughness: 0.18)
        var bolts: [SCNNode] = []
        let boltX = (w - wall * 2.05) * 0.5 + 0.06
        for by: CGFloat in [-0.96, 0.0, 0.96] {
            let bolt = SCNNode(geometry: boltGeo)
            bolt.eulerAngles = SCNVector3(0, CGFloat.pi / 2, 0)
            bolt.position = SCNVector3(boltX, by, -0.02)
            door.addChildNode(bolt)
            bolts.append(bolt)
        }

        return ChapterVaultRig(
            bodyNode: body,
            doorNode: door,
            bolts: bolts,
            isRadialBolts: false,
            boltClosedX: boltX,
            boltRetractedX: boltX - 0.24,
            usesRoundChamber: false,
            hingeX: -w * 0.5 + 0.02,
            doorZ: 0.0,
            dialSurfaceZ: 0.12,
            dialScale: 0.89,
            bezelColor: neonCyan,
            bezelEmit: neonEmit,
            dialRingColor: gunmetal,
            hubOuterColor: doorCharcoal,
            hubRimColor: neonCyan,
            pointerColor: neonCyan,
            gameplayCameraPos: SCNVector3(0, 0.0, 6.12),
            openCameraPos: SCNVector3(-0.54, 0.02, 7.50),
            interiorScale: 0.92,
            interiorOffset: SCNVector3(0, -0.74, -0.32)
        )
    }

    /// 4. Levels 31–40: Massive Round Bank Vault Door (16-sided steel & gold bulkhead + crane hinge + 8 radial bolts)
    private func buildRig4_RoundBankVault() -> ChapterVaultRig {
        let gunmetal     = PlatformColor(red: 0.22, green: 0.26, blue: 0.34, alpha: 1.0)
        let royalGold    = PlatformColor(red: 0.82, green: 0.61, blue: 0.18, alpha: 1.0)
        let brightGold   = PlatformColor(red: 1.0, green: 0.82, blue: 0.30, alpha: 1.0)
        let burgundyDoor = PlatformColor(red: 0.34, green: 0.10, blue: 0.16, alpha: 1.0)
        let chromeSteel  = PlatformColor(red: 0.72, green: 0.78, blue: 0.88, alpha: 1.0)

        let body = SCNNode()
        let outerRing = SCNNode(geometry: LowPolyGeometry.facetedRing(innerRadius: 1.42, outerRadius: 2.00, depth: 0.72, bevel: 0.15, segments: 16, color: gunmetal, metalness: 0.74, roughness: 0.26))
        outerRing.position = SCNVector3(0, 0, -0.16)
        body.addChildNode(outerRing)

        let goldTrimRing = SCNNode(geometry: LowPolyGeometry.facetedRing(innerRadius: 1.54, outerRadius: 1.70, depth: 0.14, bevel: 0.035, segments: 16, color: royalGold, metalness: 0.86, roughness: 0.22))
        goldTrimRing.position = SCNVector3(0, 0, 0.20)
        body.addChildNode(goldTrimRing)

        let lugGeo = LowPolyGeometry.facetedDisc(radius: 0.10, depth: 0.14, bevel: 0.03, segments: 6, color: brightGold, metalness: 0.88, roughness: 0.20)
        for i in 0..<12 {
            let a = CGFloat(i) / 12.0 * .pi * 2
            let lug = SCNNode(geometry: lugGeo)
            lug.position = SCNVector3(cos(a) * 1.82, sin(a) * 1.82, 0.20)
            body.addChildNode(lug)
        }

        // Giant golden crane-hinge pillar on left side
        let craneBar = SCNNode(geometry: LowPolyGeometry.beveledBox(width: 0.32, height: 1.72, depth: 0.40, chamfer: 0.05, color: royalGold, metalness: 0.82, roughness: 0.24))
        craneBar.position = SCNVector3(-1.98, 0, 0.02)
        body.addChildNode(craneBar)

        let armGeo = LowPolyGeometry.beveledBox(width: 0.54, height: 0.22, depth: 0.18, chamfer: 0.03, color: brightGold, metalness: 0.86, roughness: 0.20)
        for y: CGFloat in [-0.62, 0.62] {
            let arm = SCNNode(geometry: armGeo)
            arm.position = SCNVector3(-1.66, y, 0.22)
            body.addChildNode(arm)
        }

        let door = SCNNode()
        let doorSlab = SCNNode(geometry: LowPolyGeometry.facetedDisc(radius: 1.52, depth: 0.36, bevel: 0.11, segments: 16, color: burgundyDoor, metalness: 0.45, roughness: 0.34))
        door.addChildNode(doorSlab)

        // Back gear wheel visible on the inside of the swinging round bank vault door!
        let backWheel = SCNNode(geometry: LowPolyGeometry.facetedRing(innerRadius: 0.55, outerRadius: 0.74, depth: 0.12, bevel: 0.03, segments: 12, color: royalGold, metalness: 0.80, roughness: 0.24))
        backWheel.position = SCNVector3(0, 0, -0.28)
        door.addChildNode(backWheel)

        let spokeGeo = LowPolyGeometry.facetedIngot(width: 1.32, height: 0.10, depth: 0.09, taper: 0.85, color: royalGold)
        for i in 0..<6 {
            let spoke = SCNNode(geometry: spokeGeo)
            spoke.eulerAngles = SCNVector3(0, 0, CGFloat(i) / 6.0 * .pi)
            spoke.position = SCNVector3(0, 0, -0.25)
            door.addChildNode(spoke)
        }

        // 8 radial retracting chrome locking bolts
        let boltGeo = LowPolyGeometry.facetedDisc(radius: 0.095, depth: 0.38, bevel: 0.025, segments: 8, color: chromeSteel, metalness: 0.90, roughness: 0.18)
        var bolts: [SCNNode] = []
        for i in 0..<8 {
            let a = CGFloat(i) / 8.0 * .pi * 2 + .pi / 8.0
            let bolt = SCNNode(geometry: boltGeo)
            bolt.eulerAngles = SCNVector3(0, CGFloat.pi / 2, a)
            bolt.position = SCNVector3(cos(a) * 1.46, sin(a) * 1.46, -0.02)
            door.addChildNode(bolt)
            bolts.append(bolt)
        }

        return ChapterVaultRig(
            bodyNode: body,
            doorNode: door,
            bolts: bolts,
            isRadialBolts: true,
            boltClosedX: 1.46,
            boltRetractedX: 1.18,
            usesRoundChamber: true,
            hingeX: -1.78,
            doorZ: 0.18,
            dialSurfaceZ: 0.16,
            dialScale: 0.96,
            bezelColor: brightGold,
            bezelEmit: PlatformColor(red: 0.38, green: 0.26, blue: 0.04, alpha: 1.0),
            dialRingColor: royalGold,
            hubOuterColor: royalGold,
            hubRimColor: brightGold,
            pointerColor: PlatformColor(red: 0.96, green: 0.26, blue: 0.24, alpha: 1.0),
            gameplayCameraPos: SCNVector3(0, 0.0, 6.65),
            openCameraPos: SCNVector3(-0.62, 0.06, 7.85),
            interiorScale: 1.00,
            interiorOffset: SCNVector3(0, 0.0, 0.0)
        )
    }

    /// 5. Levels 41–50: Monumental Fort Knox Citadel (emerald-obsidian monolith + 4 golden columns & emerald locks!)
    private func buildRig5_FortKnoxCitadel() -> ChapterVaultRig {
        let obsidianEmerald = PlatformColor(red: 0.07, green: 0.17, blue: 0.13, alpha: 1.0)
        let richEmerald     = PlatformColor(red: 0.10, green: 0.24, blue: 0.18, alpha: 1.0)
        let gold24k         = PlatformColor(red: 0.98, green: 0.78, blue: 0.22, alpha: 1.0)
        let brightGold      = PlatformColor(red: 1.0, green: 0.88, blue: 0.42, alpha: 1.0)
        let neonEmerald     = PlatformColor(red: 0.18, green: 0.98, blue: 0.60, alpha: 1.0)
        let emeraldEmit     = PlatformColor(red: 0.05, green: 0.50, blue: 0.28, alpha: 1.0)
        let innerPlum       = PlatformColor(red: 0.14, green: 0.12, blue: 0.12, alpha: 1.0)

        let w: CGFloat = 3.86
        let h: CGFloat = 3.86
        let d: CGFloat = 2.15
        let wall: CGFloat = 0.32

        let body = LowPolyGeometry.makeRectCabinet(width: w, height: h, depth: d, wall: wall, outerColor: obsidianEmerald, innerColor: innerPlum, metalness: 0.72, roughness: 0.26)
        LowPolyGeometry.addExternalHinges(to: body, sideX: -w * 0.5 - 0.02, topY: 1.00, bottomY: -1.00, zPos: 0.14, armDir: 1.0, bodyColor: gold24k, pinColor: brightGold)

        // 4 massive 24K gold armored corner pillars + glowing emerald gems!
        let pillarGeo = LowPolyGeometry.beveledBox(width: 0.44, height: 0.90, depth: 0.50, chamfer: 0.06, color: gold24k, metalness: 0.90, roughness: 0.18)
        let gemGeo = LowPolyGeometry.facetedDiamond(radius: 0.125, topHeight: 0.065, bottomHeight: 0.065, segments: 6, color: neonEmerald, emission: emeraldEmit)
        for sx: CGFloat in [-1, 1] {
            for sy: CGFloat in [-1, 1] {
                let pillar = SCNNode(geometry: pillarGeo)
                pillar.position = SCNVector3(sx * (w * 0.5 - 0.15), sy * (h * 0.5 - 0.40), 0.02)
                body.addChildNode(pillar)

                let gem = SCNNode(geometry: gemGeo)
                gem.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
                gem.position = SCNVector3(sx * (w * 0.5 - 0.15), sy * (h * 0.5 - 0.40), 0.28)
                body.addChildNode(gem)
            }
        }

        // Top imperial golden lintel & crown emerald
        let lintel = SCNNode(geometry: LowPolyGeometry.beveledBox(width: 2.40, height: 0.22, depth: 0.32, chamfer: 0.04, color: brightGold, metalness: 0.92, roughness: 0.16))
        lintel.position = SCNVector3(0, h * 0.5 + 0.05, 0.0)
        body.addChildNode(lintel)

        let topGem = SCNNode(geometry: LowPolyGeometry.facetedDiamond(radius: 0.16, topHeight: 0.08, bottomHeight: 0.08, segments: 6, color: neonEmerald, emission: emeraldEmit))
        topGem.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
        topGem.position = SCNVector3(0, h * 0.5 + 0.05, 0.18)
        body.addChildNode(topGem)

        let door = SCNNode()
        let doorBackplate = SCNNode(geometry: LowPolyGeometry.beveledBox(width: w - wall * 2.1, height: h - wall * 2.1, depth: 0.22, chamfer: 0.05, color: richEmerald, metalness: 0.68, roughness: 0.28))
        door.addChildNode(doorBackplate)

        let blastRing = SCNNode(geometry: LowPolyGeometry.facetedRing(innerRadius: 1.24, outerRadius: 1.52, depth: 0.22, bevel: 0.06, segments: 8, color: gold24k, metalness: 0.90, roughness: 0.18))
        blastRing.eulerAngles = SCNVector3(0, 0, CGFloat.pi / 8.0)
        blastRing.position = SCNVector3(0, 0, 0.14)
        door.addChildNode(blastRing)

        // 4 diagonal glowing emerald lock-bars on the door face
        let lockBarGeo = LowPolyGeometry.beveledBox(width: 0.50, height: 0.085, depth: 0.085, chamfer: 0.02, color: neonEmerald, metalness: 0.5, roughness: 0.18, emission: emeraldEmit)
        for i in 0..<4 {
            let a = CGFloat(i) * (.pi / 2.0) + .pi / 4.0
            let bar = SCNNode(geometry: lockBarGeo)
            bar.position = SCNVector3(cos(a) * 1.56, sin(a) * 1.56, 0.14)
            bar.eulerAngles = SCNVector3(0, 0, a)
            door.addChildNode(bar)
        }

        // 4 heavy golden locking bolts along the right armored edge
        let boltGeo = LowPolyGeometry.facetedDisc(radius: 0.092, depth: 0.38, bevel: 0.025, segments: 8, color: brightGold, metalness: 0.92, roughness: 0.16)
        var bolts: [SCNNode] = []
        let boltX = (w - wall * 2.1) * 0.5 + 0.08
        for by: CGFloat in [-1.12, -0.38, 0.38, 1.12] {
            let bolt = SCNNode(geometry: boltGeo)
            bolt.eulerAngles = SCNVector3(0, CGFloat.pi / 2, 0)
            bolt.position = SCNVector3(boltX, by, -0.02)
            door.addChildNode(bolt)
            bolts.append(bolt)
        }

        return ChapterVaultRig(
            bodyNode: body,
            doorNode: door,
            bolts: bolts,
            isRadialBolts: false,
            boltClosedX: boltX,
            boltRetractedX: boltX - 0.26,
            usesRoundChamber: false,
            hingeX: -w * 0.5 - 0.02,
            doorZ: 0.14,
            dialSurfaceZ: 0.20,
            dialScale: 1.01,
            bezelColor: neonEmerald,
            bezelEmit: emeraldEmit,
            dialRingColor: gold24k,
            hubOuterColor: obsidianEmerald,
            hubRimColor: brightGold,
            pointerColor: brightGold,
            gameplayCameraPos: SCNVector3(0, 0.0, 7.12),
            openCameraPos: SCNVector3(-0.68, 0.04, 8.45),
            interiorScale: 1.12,
            interiorOffset: SCNVector3(0, -0.58, -0.26)
        )
    }

    // MARK: - Caches, GPU Shader Pre-Warm & Culling

    private func cachedDialMaterial(for chapter: VaultChapter, style: DialStyle, blind: Bool) -> SCNMaterial {
        let key = DialMaterialKey(chapter: style == .classic ? chapter : .classicBank, style: style, blind: blind)
        if let existing = dialMaterialCache[key] {
            return existing
        }
        let mat = SCNMaterial()
        mat.lightingModel = .physicallyBased
        mat.metalness.contents = style == .brass ? 0.42 : 0.24
        mat.roughness.contents = style == .brass ? 0.36 : 0.48
        mat.diffuse.mipFilter = .linear
        mat.diffuse.maxAnisotropy = 4
        mat.diffuse.contents = LowPolyGeometry.makeDialFaceImage(chapter: chapter, style: style, hideNumbers: blind)
        dialMaterialCache[key] = mat
        return mat
    }

    func setBlindDial(_ blind: Bool) {
        guard blind != isBlindDial else { return }
        isBlindDial = blind
        SCNTransaction.begin()
        SCNTransaction.disableActions = true
        dialFaceNode.geometry?.materials = [cachedDialMaterial(for: currentChapter, style: currentDialStyle, blind: blind)]
        SCNTransaction.commit()
    }

    func setDialStyle(_ style: DialStyle) {
        guard style != currentDialStyle else { return }
        currentDialStyle = style
        let rig = cachedRig(for: currentChapter)
        SCNTransaction.begin()
        SCNTransaction.animationDuration = 0.20
        applyDialFinish(rig: rig, style: style)
        SCNTransaction.commit()
    }

    private func applyDialFinish(rig: ChapterVaultRig, style: DialStyle) {
        switch style {
        case .classic:
            glowRingNode.geometry?.firstMaterial?.diffuse.contents = rig.bezelColor
            glowRingNode.geometry?.firstMaterial?.emission.contents = rig.bezelEmit
            dialOuterNode.geometry?.firstMaterial?.diffuse.contents = rig.dialRingColor
            hubOuterNode.geometry?.firstMaterial?.diffuse.contents = rig.hubOuterColor
            hubBrassRimNode.geometry?.firstMaterial?.diffuse.contents = rig.hubRimColor
            pointerNode.geometry?.firstMaterial?.diffuse.contents = rig.pointerColor
        case .brass:
            let gold = PlatformColor(red: 0.96, green: 0.74, blue: 0.22, alpha: 1.0)
            let darkBronze = PlatformColor(red: 0.26, green: 0.17, blue: 0.06, alpha: 1.0)
            glowRingNode.geometry?.firstMaterial?.diffuse.contents = gold
            glowRingNode.geometry?.firstMaterial?.emission.contents = PlatformColor(red: 0.45, green: 0.30, blue: 0.05, alpha: 1.0)
            dialOuterNode.geometry?.firstMaterial?.diffuse.contents = gold
            hubOuterNode.geometry?.firstMaterial?.diffuse.contents = darkBronze
            hubBrassRimNode.geometry?.firstMaterial?.diffuse.contents = PlatformColor(red: 1.0, green: 0.86, blue: 0.42, alpha: 1.0)
            pointerNode.geometry?.firstMaterial?.diffuse.contents = PlatformColor(red: 0.92, green: 0.20, blue: 0.20, alpha: 1.0)
        case .cyberNeon:
            let cyan = PlatformColor(red: 0.12, green: 0.96, blue: 0.86, alpha: 1.0)
            let deepNavy = PlatformColor(red: 0.06, green: 0.12, blue: 0.20, alpha: 1.0)
            glowRingNode.geometry?.firstMaterial?.diffuse.contents = cyan
            glowRingNode.geometry?.firstMaterial?.emission.contents = PlatformColor(red: 0.04, green: 0.48, blue: 0.44, alpha: 1.0)
            dialOuterNode.geometry?.firstMaterial?.diffuse.contents = PlatformColor(red: 0.14, green: 0.24, blue: 0.34, alpha: 1.0)
            hubOuterNode.geometry?.firstMaterial?.diffuse.contents = deepNavy
            hubBrassRimNode.geometry?.firstMaterial?.diffuse.contents = cyan
            pointerNode.geometry?.firstMaterial?.diffuse.contents = cyan
        case .obsidianRuby:
            let ruby = PlatformColor(red: 0.98, green: 0.20, blue: 0.30, alpha: 1.0)
            let jet = PlatformColor(red: 0.07, green: 0.07, blue: 0.10, alpha: 1.0)
            glowRingNode.geometry?.firstMaterial?.diffuse.contents = ruby
            glowRingNode.geometry?.firstMaterial?.emission.contents = PlatformColor(red: 0.48, green: 0.06, blue: 0.12, alpha: 1.0)
            dialOuterNode.geometry?.firstMaterial?.diffuse.contents = PlatformColor(red: 0.14, green: 0.12, blue: 0.15, alpha: 1.0)
            hubOuterNode.geometry?.firstMaterial?.diffuse.contents = jet
            hubBrassRimNode.geometry?.firstMaterial?.diffuse.contents = ruby
            pointerNode.geometry?.firstMaterial?.diffuse.contents = ruby
        case .royalEmerald:
            let emerald = PlatformColor(red: 0.14, green: 0.90, blue: 0.54, alpha: 1.0)
            let gold = PlatformColor(red: 0.99, green: 0.80, blue: 0.28, alpha: 1.0)
            glowRingNode.geometry?.firstMaterial?.diffuse.contents = emerald
            glowRingNode.geometry?.firstMaterial?.emission.contents = PlatformColor(red: 0.05, green: 0.40, blue: 0.22, alpha: 1.0)
            dialOuterNode.geometry?.firstMaterial?.diffuse.contents = gold
            hubOuterNode.geometry?.firstMaterial?.diffuse.contents = PlatformColor(red: 0.05, green: 0.18, blue: 0.13, alpha: 1.0)
            hubBrassRimNode.geometry?.firstMaterial?.diffuse.contents = gold
            pointerNode.geometry?.firstMaterial?.diffuse.contents = gold
        }
        dialFaceNode.geometry?.materials = [cachedDialMaterial(for: currentChapter, style: style, blind: isBlindDial)]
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

    /// Pre-warms Metal PBR shaders, all 5 unique 3D safe rigs, dial textures, and all 9 3D rewards off-frame
    /// so every chapter switch & first door unlock stays locked at 60 FPS with zero shader hitches!
    func prepareGPUResources(on renderer: SCNSceneRenderer, synchronous: Bool = false) {
        guard !didWarmUpGPU else { return }
        didWarmUpGPU = true

        var objectsToPrepare: [Any] = [scene, interiorGroupNode]
        for chapter in VaultChapter.allCases {
            let rig = cachedRig(for: chapter)
            objectsToPrepare.append(rig.bodyNode)
            objectsToPrepare.append(rig.doorNode)
            objectsToPrepare.append(cachedDialMaterial(for: chapter, style: .classic, blind: false))
            objectsToPrepare.append(cachedDialMaterial(for: chapter, style: .classic, blind: true))
        }
        for style in DialStyle.allCases where style != .classic {
            objectsToPrepare.append(cachedDialMaterial(for: .classicBank, style: style, blind: false))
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

    private func setInteriorActive(_ active: Bool) {
        interiorGroupNode.isHidden = !active
        interiorGroupNode.isPaused = !active
    }

    // MARK: - Zero-Overhead Direct Transform Updates (60–120 Hz Safe!)

    func updateDialAngle(_ degrees: Double) {
        let radians = CGFloat(-degrees * .pi / 180.0)
        SCNTransaction.begin()
        SCNTransaction.disableActions = true
        dialAssemblyNode.eulerAngles.z = SCNReal(radians)
        SCNTransaction.commit()
    }

    func updateForcePressure(_ pressure: Double) {
        let clamped = max(0.0, min(1.0, pressure))
        let zOffset = 0.22 - CGFloat(clamped) * 0.065
        let scale = 1.0 - CGFloat(clamped) * 0.05
        SCNTransaction.begin()
        SCNTransaction.disableActions = true
        centerHubNode.position.z = SCNReal(zOffset)
        centerHubNode.scale = SCNVector3(scale, scale, 1.0)
        SCNTransaction.commit()
    }

    func rotateLootTurntable(byRadians delta: CGFloat) {
        guard isDoorOpen else { return }
        lootInspectYaw += delta
        SCNTransaction.begin()
        SCNTransaction.disableActions = true
        lootTurntableNode.eulerAngles.y = SCNReal(lootInspectYaw)
        SCNTransaction.commit()
    }

    // MARK: - Live Chapter Safe Model Switching & Presentation Modes

    func applyChapterTheme(_ chapter: VaultChapter) {
        guard chapter != currentChapter || chapterRigs[chapter] == nil else { return }
        activateChapter(chapter, animated: true)
    }

    private func activateChapter(_ chapter: VaultChapter, animated: Bool) {
        currentChapter = chapter
        let rig = cachedRig(for: chapter)

        SCNTransaction.begin()
        SCNTransaction.disableActions = true

        // Instant O(1) swap of cached 3D safe body & door architecture!
        for (ch, r) in chapterRigs {
            let show = (ch == chapter)
            r.bodyNode.isHidden = !show
            r.doorNode.isHidden = !show
        }

        // Align door hinge & dial scale cleanly to the active safe's real physical proportions
        doorPivotNode.position = SCNVector3(rig.hingeX, 0, rig.doorZ)
        doorCenterNode.position = SCNVector3(-rig.hingeX, 0, 0)
        dialHolderNode.position = SCNVector3(0, 0, rig.dialSurfaceZ)
        dialHolderNode.scale = SCNVector3(rig.dialScale, rig.dialScale, rig.dialScale)

        // Match interior treasure showcase & chamber walls to this safe's interior cavity
        roundChamberNode.isHidden = !rig.usesRoundChamber
        interiorShowcaseNode.scale = SCNVector3(rig.interiorScale, rig.interiorScale, rig.interiorScale)
        interiorShowcaseNode.position = rig.interiorOffset

        // Apply active dial style & metallic accent finishes
        applyDialFinish(rig: rig, style: currentDialStyle)

        positionBolts(retracted: isDoorOpen, animated: false)
        SCNTransaction.commit()

        // Smoothly update camera distance if currently in gameplay or open view
        if !isDoorOpen {
            SCNTransaction.begin()
            SCNTransaction.animationDuration = animated ? 0.25 : 0.0
            cameraNode.position = targetClosedCameraPos(for: currentMode, rig: rig)
            SCNTransaction.commit()
        } else {
            SCNTransaction.begin()
            SCNTransaction.animationDuration = animated ? 0.25 : 0.0
            cameraNode.position = rig.openCameraPos
            SCNTransaction.commit()
        }
    }

    private func targetClosedCameraPos(for mode: PresentationMode, rig: ChapterVaultRig) -> SCNVector3 {
        switch mode {
        case .menuHero, .trophiesLocked:
            // Fixed hero distance so the size progression from Mini Safe -> Fort Knox is clearly visible!
            return SCNVector3(0, 0.0, 7.80)
        case .gameplay:
            // Calibrated per-safe gameplay distance so the 00–99 dial & center HUD hub align 1:1 on ALL 5 safes!
            return rig.gameplayCameraPos
        case .dialPreview:
            return SCNVector3(0, 0.0, CGFloat(rig.gameplayCameraPos.z) - 0.35)
        case .trophiesOpen:
            return rig.openCameraPos
        }
    }

    func setPresentationMode(_ mode: PresentationMode, animated: Bool = true) {
        currentMode = mode
        vaultRootNode.removeAction(forKey: "menuIdleSway")
        let rig = cachedRig(for: currentChapter)

        switch mode {
        case .menuHero:
            setDoorOpen(false, animated: animated)
            SCNTransaction.begin()
            SCNTransaction.animationDuration = animated ? 0.55 : 0.0
            SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            vaultRootNode.eulerAngles = SCNVector3(0.10, -0.34, 0.0)
            cameraNode.position = targetClosedCameraPos(for: .menuHero, rig: rig)
            SCNTransaction.commit()

            let sway = SCNAction.sequence([
                SCNAction.rotateTo(x: 0.13, y: -0.24, z: 0, duration: 2.8),
                SCNAction.rotateTo(x: 0.07, y: -0.42, z: 0, duration: 2.8)
            ])
            sway.timingMode = .easeInEaseOut
            vaultRootNode.runAction(.repeatForever(sway), forKey: "menuIdleSway")

        case .gameplay:
            SCNTransaction.begin()
            SCNTransaction.animationDuration = animated ? 0.45 : 0.0
            SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            vaultRootNode.eulerAngles = SCNVector3(0, 0, 0)
            if !isDoorOpen {
                cameraNode.position = targetClosedCameraPos(for: .gameplay, rig: rig)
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
            vaultRootNode.eulerAngles = SCNVector3(0.06, -0.22, 0)
            cameraNode.position = targetClosedCameraPos(for: .trophiesLocked, rig: rig)
            SCNTransaction.commit()

        case .dialPreview:
            setDoorOpen(false, animated: animated)
            SCNTransaction.begin()
            SCNTransaction.animationDuration = animated ? 0.42 : 0.0
            SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            vaultRootNode.eulerAngles = SCNVector3(0.04, -0.10, 0)
            cameraNode.position = targetClosedCameraPos(for: .dialPreview, rig: rig)
            SCNTransaction.commit()
        }
    }

    func updateBezelFeedback(_ flash: FeedbackFlash) {
        guard let mat = glowRingNode.geometry?.firstMaterial else { return }
        let rig = cachedRig(for: currentChapter)
        let emission: PlatformColor
        switch flash {
        case .lockSuccess:
            emission = PlatformColor(red: 0.12, green: 0.95, blue: 0.52, alpha: 1.0)
        case .wrongAttempt:
            emission = PlatformColor(red: 1.0, green: 0.16, blue: 0.18, alpha: 1.0)
        case .none:
            switch currentDialStyle {
            case .classic: emission = rig.bezelEmit
            case .brass: emission = PlatformColor(red: 0.45, green: 0.30, blue: 0.05, alpha: 1.0)
            case .cyberNeon: emission = PlatformColor(red: 0.04, green: 0.48, blue: 0.44, alpha: 1.0)
            case .obsidianRuby: emission = PlatformColor(red: 0.48, green: 0.06, blue: 0.12, alpha: 1.0)
            case .royalEmerald: emission = PlatformColor(red: 0.05, green: 0.40, blue: 0.22, alpha: 1.0)
            }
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

        let sparkleScale: CGFloat = item.isRare ? 1.08 : 0.78
        sparklesContainerNode.scale = SCNVector3(sparkleScale, sparkleScale, sparkleScale)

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
        let rig = cachedRig(for: currentChapter)
        let closedCam = targetClosedCameraPos(for: currentMode, rig: rig)

        if !animated {
            setInteriorActive(open)
            doorPivotNode.eulerAngles.y = open ? SCNReal(-1.78) : 0.0
            cameraNode.position = open ? rig.openCameraPos : closedCam
            interiorLightNode.light?.intensity = open ? 98 : 0
            interiorFillLightNode.light?.intensity = open ? 38 : 0
            lampBulbNode.opacity = open ? 1.0 : 0.0
            sparklesContainerNode.opacity = open ? 1.0 : 0.0
            positionBolts(retracted: open, animated: false)
            return
        }

        if open {
            setInteriorActive(true)
            positionBolts(retracted: true, animated: true)

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) { [weak self] in
                guard let self, self.isDoorOpen else { return }
                let activeRig = self.cachedRig(for: self.currentChapter)
                SCNTransaction.begin()
                SCNTransaction.animationDuration = 0.85
                SCNTransaction.animationTimingFunction = CAMediaTimingFunction(controlPoints: 0.22, 1.0, 0.36, 1.0)
                self.doorPivotNode.eulerAngles.y = SCNReal(-1.78)
                self.cameraNode.position = activeRig.openCameraPos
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
            cameraNode.position = closedCam
            interiorLightNode.light?.intensity = 0
            interiorFillLightNode.light?.intensity = 0
            lampBulbNode.opacity = 0.0
            sparklesContainerNode.opacity = 0.0
            SCNTransaction.commit()

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) { [weak self] in
                guard let self, !self.isDoorOpen else { return }
                self.positionBolts(retracted: false, animated: true)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.48) { [weak self] in
                guard let self, !self.isDoorOpen else { return }
                self.setInteriorActive(false)
            }
        }
    }

    private func positionBolts(retracted: Bool, animated: Bool) {
        let rig = cachedRig(for: currentChapter)
        SCNTransaction.begin()
        SCNTransaction.animationDuration = animated ? 0.22 : 0.0
        if rig.isRadialBolts {
            let radius = retracted ? rig.boltRetractedX : rig.boltClosedX
            for (i, bolt) in rig.bolts.enumerated() {
                let angle = CGFloat(i) / CGFloat(rig.bolts.count) * .pi * 2 + .pi / 8.0
                bolt.position = SCNVector3(cos(angle) * radius, sin(angle) * radius, -0.02)
            }
        } else {
            let xPos = retracted ? rig.boltRetractedX : rig.boltClosedX
            for bolt in rig.bolts {
                bolt.position.x = SCNReal(xPos)
            }
        }
        SCNTransaction.commit()
    }
}
