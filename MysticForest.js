import * as THREE from 'three';

export function setupMysticForest(scene) {
    // Clear existing scene objects specific to other regions (lights, fog, background)
    // This is a simple clearing strategy; a more robust scene manager would be better for complex transitions.
    const objectsToRemove = [];
    scene.traverse(child => {
        if (child.isLight || child.name === "SkyMesh" || child.name === "WaterMesh" || child.name === "SunMeshForGodRays" || child.name === "DustMotes" || child.name === "CloudSystem") {
            objectsToRemove.push(child);
        }
    });
    objectsToRemove.forEach(child => scene.remove(child));
    if (scene.fog) scene.fog = null;
    if (scene.background) scene.background = null;


    // Mystic Forest Atmosphere
    scene.background = new THREE.Color(0x081405); // Very dark green
    scene.fog = new THREE.FogExp2(0x081405, 0.03); // Dense, dark green fog

    // Lighting for the forest
    const ambientLight = new THREE.AmbientLight(0x404040, 0.8); // Dim ambient light
    scene.add(ambientLight);

    const moonLight = new THREE.DirectionalLight(0x707080, 0.6); // Pale moonlight
    moonLight.position.set(15, 25, 10);
    moonLight.castShadow = true;
    moonLight.shadow.mapSize.width = 1024; // Adjust for performance/quality
    moonLight.shadow.mapSize.height = 1024;
    moonLight.shadow.camera.near = 0.5;
    moonLight.shadow.camera.far = 100;
    // Define shadow camera frustum for better shadow distribution
    const shadowCamSize = 30;
    moonLight.shadow.camera.left = -shadowCamSize;
    moonLight.shadow.camera.right = shadowCamSize;
    moonLight.shadow.camera.top = shadowCamSize;
    moonLight.shadow.camera.bottom = -shadowCamSize;
    scene.add(moonLight);

    // Ground
    const groundGeometry = new THREE.PlaneGeometry(100, 100);
    const groundMaterial = new THREE.MeshStandardMaterial({ 
        color: 0x1a2a10, // Dark, mossy green
        roughness: 0.9,
        metalness: 0.1
    });
    const groundMesh = new THREE.Mesh(groundGeometry, groundMaterial);
    groundMesh.rotation.x = -Math.PI / 2;
    groundMesh.receiveShadow = true;
    groundMesh.name = "ForestGround";
    scene.add(groundMesh);

    // Simple "Trees"
    const treeMaterial = new THREE.MeshStandardMaterial({
        color: 0x223311, // Dark green for trunks/foliage
        roughness: 0.8,
        metalness: 0.2,
    });

    const trunkGeometry = new THREE.CylinderGeometry(0.3, 0.5, 5, 8); // RadiusTop, RadiusBottom, Height, Segments
    const foliageGeometry = new THREE.ConeGeometry(2, 4, 8); // Radius, Height, Segments

    for (let i = 0; i < 30; i++) {
        const treeGroup = new THREE.Group();

        const trunk = new THREE.Mesh(trunkGeometry, treeMaterial);
        trunk.castShadow = true;
        trunk.receiveShadow = true;
        trunk.position.y = 2.5; // Half of height 5

        const foliage = new THREE.Mesh(foliageGeometry, treeMaterial);
        foliage.castShadow = true;
        foliage.receiveShadow = true;
        foliage.position.y = 5 + 2; // Trunk height + half of foliage height

        treeGroup.add(trunk);
        treeGroup.add(foliage);
        
        treeGroup.position.x = THREE.MathUtils.randFloatSpread(90);
        treeGroup.position.z = THREE.MathUtils.randFloatSpread(90);
        // Ensure trees are not too close to the center spawn (0,0) initially
        if (Math.abs(treeGroup.position.x) < 5 && Math.abs(treeGroup.position.z) < 5) {
            treeGroup.position.x += Math.sign(treeGroup.position.x) * 5 || 5;
            treeGroup.position.z += Math.sign(treeGroup.position.z) * 5 || 5;
        }

        treeGroup.name = `MysticTree_${i}`;
        scene.add(treeGroup);
    }
    
    console.log("Mystic Forest environment setup complete.");
    // Return an object containing key elements if needed for interaction later
    return {
        ground: groundMesh,
        ambientLight: ambientLight,
        moonLight: moonLight
        // Add other elements if they need to be referenced
    };
}