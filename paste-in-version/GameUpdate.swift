import Foundation
import SceneKit
import UIKit

extension GameModel {

    func look(dx: CGFloat, dy: CGFloat) {
        if phase != .playing { return }
        let sensitivity: Float = Float(lookSensitivity)
        cameraYaw -= Float(dx) * 0.006 * sensitivity
        let pitchChange: Float = Float(dy) * 0.0035 * sensitivity
        cameraPitch = clampFloat(cameraPitch + (invertLook ? -pitchChange : pitchChange), 0.18, 0.95)
    }

    func resetCamera() {
        cameraYaw = playerHeading + Float.pi
        cameraPitch = 0.48
        cameraDistance = Float(settingsCameraDistance)
        updateCamera(snap: true)
        showMessage("🎥 Camera reset behind you. Drag the right side to look around.")
    }

    func update(dt: Float) {
        // The menu shows the seeded world slowly orbiting behind the title.
        if phase == .menu {
            cameraYaw += dt * 0.05
            updateCamera(snap: false)
            animateCore(dt: dt)
            return
        }
        if phase != .playing { return }

        elapsed += dt

        if messageTimer > 0 {
            messageTimer -= dt
            if messageTimer <= 0 {
                message = ""
            }
        }

        updateMovement(dt: dt)
        updateCamera(snap: false)
        animateCore(dt: dt)
        updateMachines(dt: dt)
        updateRobots(dt: dt)
        updateEnemies(dt: dt)
        updateBeltItems(dt: dt)
        updateVillagers(dt: dt)
        updatePlantedTrees(dt: dt)
        updateHunger(dt: dt)
        if attackCooldown > 0 {
            attackCooldown -= dt
        }
        hurtTimer += dt
        if hurtTimer > 8 && playerHealth < 100 && hunger > 0 {
            playerHealth = min(100, playerHealth + dt * 2.2)
        }

        if selectedBuilding != nil {
            updatePreview()
        }

        chunkTimer += dt
        if chunkTimer >= 0.45 {
            chunkTimer = 0
            updateChunks()
        } else if let next = chunkQueue.first {
            // Stream one extra chunk per frame so exploring stays smooth.
            loadChunk(next)
            chunkQueue.removeFirst()
        }

        nearbyTimer += dt
        if nearbyTimer >= 0.3 {
            nearbyTimer = 0
            updateNearbyText()
        }

        objectiveTimer += dt
        if objectiveTimer >= 0.8 {
            objectiveTimer = 0
            checkObjectives()
        }
        powerWarningTimer += dt
        if powerWarningTimer >= 14 {
            powerWarningTimer = 0
            if !hasEnoughPower {
                showMessage("⚡ Not enough power (\(powerUsed)/\(powerGenerated)) — machines are slow. Build a Solar Panel ☀️", seconds: 4)
            }
        }

        autosaveTimer += dt
        if autosaveTimer >= 20 {
            autosaveTimer = 0
            saveGame()
        }
    }

    func animateCore(dt: Float) {
        // Mountains and clouds travel with the player.
        backdropNode.position = SCNVector3(x: playerPosition.x, y: 0, z: playerPosition.z)
        backdropNode.eulerAngles.y = elapsed * 0.004
        if let crystal = coreCrystal {
            crystal.eulerAngles.y += dt * 1.4
            crystal.position.y = 3.25 + sinf(elapsed * 2.0) * 0.14
        }
        // Gentle day cycle: the sun swings and softens, never pitch black.
        let cycle: Float = (elapsed.truncatingRemainder(dividingBy: 300)) / 300
        let sunAngle: Float = cycle * Float.pi * 2
        let height: Float = 38 + sinf(sunAngle) * 22
        sunNode.position = SCNVector3(x: playerPosition.x + cosf(sunAngle) * 55, y: height, z: playerPosition.z + 28)
        sunNode.look(at: playerPosition, up: SCNVector3(x: 0, y: 1, z: 0), localFront: SCNVector3(x: 0, y: 0, z: -1))
        if let light = sunNode.light {
            light.intensity = CGFloat(760 + max(0, sinf(sunAngle)) * 340)
        }
    }

    func updateMovement(dt: Float) {
        let inputMagnitude: Float = sqrtf(joystickX * joystickX + joystickY * joystickY)
        var targetVelocityX: Float = 0
        var targetVelocityZ: Float = 0

        if inputMagnitude > 0.08 {
            let forward: (Float, Float) = cameraForwardXZ()
            // Right vector for this camera setup.
            let rightX: Float = cosf(cameraYaw)
            let rightZ: Float = -sinf(cameraYaw)
            var moveX: Float = forward.0 * joystickY + rightX * joystickX
            var moveZ: Float = forward.1 * joystickY + rightZ * joystickX
            let length: Float = sqrtf(moveX * moveX + moveZ * moveZ)
            if length > 0.001 {
                moveX /= length
                moveZ /= length
                let pushingFully: Bool = inputMagnitude > 0.92
                if sprinting != pushingFully {
                    sprinting = pushingFully
                }
                let baseSpeed: Float = hasBoots ? 8.6 : 7.0
                let speed: Float = (pushingFully ? baseSpeed * 1.5 : baseSpeed) * min(1.0, inputMagnitude)
                targetVelocityX = moveX * speed
                targetVelocityZ = moveZ * speed
                playerHeading = atan2f(moveX, moveZ)
            }
        }

        // Smooth acceleration instead of instant starts and stops.
        let blend: Float = min(1.0, dt * 9)
        velocityX += (targetVelocityX - velocityX) * blend
        velocityZ += (targetVelocityZ - velocityZ) * blend

        // Move one axis at a time so the player slides along obstacles.
        let nextX: SCNVector3 = SCNVector3(x: playerPosition.x + velocityX * dt, y: 0, z: playerPosition.z)
        if canStand(at: nextX) {
            playerPosition = nextX
        } else {
            velocityX = 0
        }
        let nextZ: SCNVector3 = SCNVector3(x: playerPosition.x, y: 0, z: playerPosition.z + velocityZ * dt)
        if canStand(at: nextZ) {
            playerPosition = nextZ
        } else {
            velocityZ = 0
        }

        let speedNow: Float = sqrtf(velocityX * velocityX + velocityZ * velocityZ)
        if speedNow > 0.4 {
            walkPhase += dt * speedNow * 1.55
        }
        // Jump physics.
        if jumpVelocity != 0 || jumpY > 0 {
            jumpY += jumpVelocity * dt
            jumpVelocity -= 17 * dt
            if jumpY <= 0 {
                jumpY = 0
                jumpVelocity = 0
            }
        }
        let bob: Float = speedNow > 0.4 ? abs(sinf(walkPhase)) * 0.1 : 0
        playerNode.position = SCNVector3(x: playerPosition.x, y: bob + jumpY, z: playerPosition.z)
        // Swing arms and legs in opposite pairs, Minecraft-style.
        let swing: Float = speedNow > 0.4 ? sinf(walkPhase) * 0.75 : 0
        playerLeftLeg?.eulerAngles.x = swing
        playerRightLeg?.eulerAngles.x = -swing
        playerLeftArm?.eulerAngles.x = -swing * 0.85
        if let head = playerHead {
            head.position.y = 2.42 + (speedNow > 0.4 ? abs(sinf(walkPhase)) * 0.05 : 0)
        }

        // Turn smoothly toward the heading.
        var angleDifference: Float = playerHeading - playerNode.eulerAngles.y
        while angleDifference > Float.pi { angleDifference -= Float.pi * 2 }
        while angleDifference < -Float.pi { angleDifference += Float.pi * 2 }
        playerNode.eulerAngles.y += angleDifference * min(1.0, dt * 12)

        if swingTimer > 0 {
            swingTimer -= dt
            let progress: Float = 1.0 - max(0, swingTimer) / 0.32
            playerArm?.eulerAngles.x = -sinf(progress * Float.pi) * 1.25
        } else {
            playerArm?.eulerAngles.x = speedNow > 0.4 ? sinf(walkPhase) * 0.64 : 0
        }
    }

    func canStand(at position: SCNVector3) -> Bool {
        // If already inside a collider (saved/respawn overlap), always
        // allow moving so the player can escape instead of locking up.
        if isBlocked(at: playerPosition) {
            return true
        }
        return !isBlocked(at: position)
    }

    func isBlocked(at position: SCNVector3) -> Bool {
        // Squared distances only: this runs twice per frame.
        // Blocked means INSIDE a collider. (This was once inverted -
        // open ground counted as blocked - which trapped the player
        // in a bubble around spawn. Keep the returns this way round.)
        if distanceSquaredXZ(position, corePosition) < 2.9 * 2.9 {
            return true
        }
        for building in buildings {
            if !building.kind.blocksMovement { continue }
            let radius: Float = building.kind.isBuildingPiece ? 1.15 : 2.0
            if distanceSquaredXZ(position, building.position) < radius * radius {
                return true
            }
        }
        for resource in resources.values {
            let limit: Float = resource.kind.collisionRadius + 0.45
            if distanceSquaredXZ(position, resource.position) < limit * limit {
                return true
            }
        }
        return false
    }

    func updateCamera(snap: Bool) {
        // Safety net: the camera node must always be in the scene graph,
        // or the view renders from wherever it was left behind.
        if cameraNode.parent == nil {
            scene.rootNode.addChildNode(cameraNode)
        }
        let horizontal: Float = cosf(cameraPitch) * cameraDistance
        let height: Float = sinf(cameraPitch) * cameraDistance
        let target: SCNVector3 = SCNVector3(
            x: playerPosition.x + sinf(cameraYaw) * horizontal,
            y: height + 1.5,
            z: playerPosition.z + cosf(cameraYaw) * horizontal
        )
        if snap {
            cameraNode.position = target
        } else {
            let blend: Float = 0.16
            cameraNode.position = SCNVector3(
                x: cameraNode.position.x + (target.x - cameraNode.position.x) * blend,
                y: cameraNode.position.y + (target.y - cameraNode.position.y) * blend,
                z: cameraNode.position.z + (target.z - cameraNode.position.z) * blend
            )
        }
        // Explicit world-up stops the camera rolling sideways.
        let lookTarget: SCNVector3 = SCNVector3(x: playerPosition.x, y: 1.7, z: playerPosition.z)
        cameraNode.look(at: lookTarget, up: SCNVector3(x: 0, y: 1, z: 0), localFront: SCNVector3(x: 0, y: 0, z: -1))
    }
}
