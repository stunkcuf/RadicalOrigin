import * as THREE from 'three';
import { Sky } from 'Sky';
export function setupShatteredShores(scene) {
    // Dynamic Sky
    const sky = new Sky();
    sky.scale.setScalar(450000); // Make sky dome very large
    scene.add(sky);
    const sun = new THREE.Vector3();
    // Sky parameters
    const effectController = {
        turbidity: 10,
        rayleigh: 2,
        mieCoefficient: 0.005,
        mieDirectionalG: 0.8,
        elevation: 20, // Sun elevation in degrees
        azimuth: 180, // Sun azimuth in degrees
        exposure: 0.5 // This will be controlled by renderer.toneMappingExposure
    };
    const uniforms = sky.material.uniforms;
    uniforms['turbidity'].value = effectController.turbidity;
    uniforms['rayleigh'].value = effectController.rayleigh;
    uniforms['mieCoefficient'].value = effectController.mieCoefficient;
    uniforms['mieDirectionalG'].value = effectController.mieDirectionalG;
    const phi = THREE.MathUtils.degToRad(90 - effectController.elevation);
    const theta = THREE.MathUtils.degToRad(effectController.azimuth);
    sun.setFromSphericalCoords(1, phi, theta);
    uniforms['sunPosition'].value.copy(sun);
    // Remove old background and fog
    scene.background = null; // Sky mesh will serve as background
    // Introduce fog that blends with the dynamic sky's horizon
    // A soft, slightly desaturated blue-grey often works well with varied sky conditions.
    // Adjust color and distances as needed for the desired effect.
    scene.fog = new THREE.Fog(0xB0C4D8, 80, 280); // Color, near distance, far distance
    // Set scene environment for reflections (can be the sky itself if rendered to a texture, or null)
    // For now, explicit null or remove envMap from water if it was using old skybox
    // scene.environment = sky; // This expects a Texture, Sky is a Mesh.
    // Ground - Sandy/Rocky Shore
    const groundGeometry = new THREE.PlaneGeometry(200, 200, 10, 10); // Simplified segments for initial static ground
    const groundMaterial = new THREE.MeshStandardMaterial({
        color: 0xd2b48c, // Sandy tan color
        roughness: 0.9,
        metalness: 0.1,
        side: THREE.DoubleSide,
    });
    const ground = new THREE.Mesh(groundGeometry, groundMaterial);
    ground.rotation.x = -Math.PI / 2; // Rotate to be horizontal
    ground.position.y = -0.5; // Slightly below origin
    ground.receiveShadow = true; // Allow ground to receive shadows
    scene.add(ground);
    // Water
    // Increased segments for wave animation
    const waterGeometry = new THREE.PlaneGeometry(200, 200, 50, 50); 
    const waterMaterial = new THREE.MeshStandardMaterial({
        color: 0x4682B4, // Steel blue, for a calm but deep water
        transparent: true,
        opacity: 0.85, // Slightly more transparent to see through, reflections will add to opacity
        roughness: 0.05, // Very smooth for sharp reflections
        metalness: 0.9,  // Highly metallic for strong reflections
        envMap: null,    // This will be set dynamically from main.js
        envMapIntensity: 1.0, // Full intensity for the dynamic reflections
        side: THREE.DoubleSide,
    });
    const water = new THREE.Mesh(waterGeometry, waterMaterial);
    // water.material.needsUpdate = true; // Not strictly needed if envMap is not changing dynamically here
    water.name = 'waterPlane'; // Assign a name to find it later if needed
    water.rotation.x = -Math.PI / 2;
    water.position.y = 0; // Water level
    scene.add(water);

    // Adjust existing lights or add new ones specific to the scene
    const ambientLight = scene.getObjectByProperty('type', 'AmbientLight');
    if (ambientLight) {
        ambientLight.intensity = 0.8; // Brighter ambient for daytime
    }

    const directionalLight = scene.getObjectByProperty('type', 'DirectionalLight');
    if (directionalLight) {
        directionalLight.intensity = 1.5; // Adjust intensity for new sky
        directionalLight.position.copy(sun).multiplyScalar(50); // Position light based on Sky's sun
        directionalLight.lookAt(0,0,0); // Ensure it's pointing towards the scene origin
        // Enable shadows for the directional light
        directionalLight.castShadow = true;
        directionalLight.shadow.mapSize.width = 2048; // Higher resolution for sharper shadows
        directionalLight.shadow.mapSize.height = 2048;
        directionalLight.shadow.camera.near = 0.5;
        directionalLight.shadow.camera.far = 500; // Adjust far plane to encompass scene
        // Define the shadow camera's frustum to better fit the scene
        directionalLight.shadow.camera.left = -100;
        directionalLight.shadow.camera.right = 100;
        directionalLight.shadow.camera.top = 100;
        directionalLight.shadow.camera.bottom = -100;
    } else {
        // Add a new directional light if not found (though main.js adds one)
        const newDirectionalLight = new THREE.DirectionalLight(0xffffff, 1.5);
        newDirectionalLight.position.copy(sun).multiplyScalar(50);
        newDirectionalLight.lookAt(0,0,0);
        newDirectionalLight.castShadow = true; // Also enable for newly created light
        newDirectionalLight.shadow.mapSize.width = 2048;
        newDirectionalLight.shadow.mapSize.height = 2048;
        newDirectionalLight.shadow.camera.near = 0.5;
        newDirectionalLight.shadow.camera.far = 500;
        newDirectionalLight.shadow.camera.left = -100;
        newDirectionalLight.shadow.camera.right = 100;
        newDirectionalLight.shadow.camera.top = 100;
        newDirectionalLight.shadow.camera.bottom = -100;
        scene.add(newDirectionalLight);
    }
    
    // ground.receiveShadow = true; // Already set above
    addScatteredRocks(scene, ground, water);
    return { ground, water };
}
function addScatteredRocks(scene, groundPlane, waterPlane) {
    const rockMaterial = new THREE.MeshStandardMaterial({
        color: 0x888888, // Greyish rock color
        roughness: 0.8,
        metalness: 0.2,
    });
    const numRocks = 15; // Number of rocks to scatter
    const groundSize = groundPlane.geometry.parameters.width; // Assuming a square plane
    for (let i = 0; i < numRocks; i++) {
        const radius = THREE.MathUtils.randFloat(0.5, 2.5); // Random size for rocks
        const detail = THREE.MathUtils.randInt(0, 1); // 0 for Dodecahedron, 1 for Icosahedron (more jagged)
        const rockGeometry = detail === 0 ? new THREE.DodecahedronGeometry(radius, 0) : new THREE.IcosahedronGeometry(radius, 0);
        
        const rock = new THREE.Mesh(rockGeometry, rockMaterial);
        // Position rocks near the shoreline or slightly in water
        // For simplicity, scatter them in a band around the center
        const angle = Math.random() * Math.PI * 2;
        // Place rocks mostly on the ground, slightly away from the very edge, or slightly into the water
        const distanceFromCenter = groundSize / 2 - THREE.MathUtils.randFloat(5, 25); 
        
        rock.position.x = Math.cos(angle) * distanceFromCenter;
        rock.position.z = Math.sin(angle) * distanceFromCenter;
        
        // Adjust Y position so they sit on the ground or slightly submerged
        // Ground is at -0.5, water at 0. Rocks are origin-centered.
        // To sit on ground, rock.position.y = groundPlane.position.y + radius / 2 (approx for varied shapes)
        // We'll make them appear slightly embedded or on top.
        rock.position.y = groundPlane.position.y + radius * 0.4 + THREE.MathUtils.randFloat(-0.2, 0.2);
        rock.rotation.x = Math.random() * Math.PI * 2;
        rock.rotation.y = Math.random() * Math.PI * 2;
        rock.rotation.z = Math.random() * Math.PI * 2;
        rock.castShadow = true;
        rock.receiveShadow = true; // Rocks can receive shadows from each other or player
        scene.add(rock);
    }
}
export function animateWater(waterMesh, elapsedTime) {
    if (!waterMesh || !waterMesh.geometry) return;
    const positions = waterMesh.geometry.attributes.position;
    const vertex = new THREE.Vector3(); // Helper Vector3 to avoid re-creation in loop
    // Wave parameters - adjust for desired effect
    const waveHeight = 0.07; // Amplitude of the waves (subtle)
    const waveLength1 = 30;  // Wavelength for the first set of waves
    const waveLength2 = 25;  // Wavelength for the second set of waves (for complexity)
    const speed1 = 0.25;     // Speed of the first wave set
    const speed2 = 0.3;      // Speed of the second wave set
    for (let i = 0; i < positions.count; i++) {
        // Get original X and Y of the vertex (on the local XY plane of the geometry)
        vertex.fromBufferAttribute(positions, i);
        // Calculate wave displacement using two sine waves for a more natural look
        // The displacement is applied to the Z component of the plane's local coordinates,
        // which becomes the Y (height) in world coordinates after the plane is rotated.
        const k1 = 2 * Math.PI / waveLength1;
        const k2 = 2 * Math.PI / waveLength2;
        const wave1 = Math.sin(k1 * vertex.x + elapsedTime * speed1) * waveHeight;
        const wave2 = Math.cos(k2 * vertex.y + elapsedTime * speed2 * 0.8) * waveHeight * 0.6; // Slightly different direction/speed
        positions.setZ(i, wave1 + wave2);
    }
    positions.needsUpdate = true; // Tell Three.js to update the geometry buffer
    waterMesh.geometry.computeVertexNormals(); // Crucial for correct lighting on the deformed surface
}