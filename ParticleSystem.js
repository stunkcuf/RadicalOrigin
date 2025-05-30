import * as THREE from 'three';

let particles;
let particleSystem; // This will hold the THREE.Points object
export function createDustMotes(scene, quality = 'medium') {
    // Determine particle count based on quality
    let particleCount;
    switch (quality.toLowerCase()) {
        case 'low':
            particleCount = 1000;
            break;
        case 'medium':
            particleCount = 5000;
            break;
        case 'high':
            particleCount = 8000;
            break;
        default:
            particleCount = 5000;
    }
    console.log(`Creating dust motes with count: ${particleCount} for quality: ${quality}`);
    // If particle system already exists, remove it and dispose of resources
    if (particleSystem) {
        scene.remove(particleSystem);
        if (particleSystem.geometry) particleSystem.geometry.dispose();
        if (particleSystem.material) particleSystem.material.dispose();
        particleSystem = null; 
    }
    const positions = [];
    const colors = [];
    const color = new THREE.Color();
    const particleGeometry = new THREE.BufferGeometry();
    for (let i = 0; i < particleCount; i++) {
        // Distribute particles in a wide area, with some height
        const x = THREE.MathUtils.randFloatSpread(200); // Spread over a large area like the ground/water
        const y = THREE.MathUtils.randFloat(1, 20);   // From just above ground to a reasonable height
        const z = THREE.MathUtils.randFloatSpread(200);
        positions.push(x, y, z);

        // Subtle color variation for dust motes (mostly white/grey)
        color.setHSL(0, 0, THREE.MathUtils.randFloat(0.6, 0.9));
        colors.push(color.r, color.g, color.b);
    }

    particleGeometry.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
    particleGeometry.setAttribute('color', new THREE.Float32BufferAttribute(colors, 3));

    const particleMaterial = new THREE.PointsMaterial({
        size: 0.05,
        vertexColors: true,
        transparent: true,
        opacity: 0.7,
        blending: THREE.AdditiveBlending, // Brighter where particles overlap
        depthWrite: false // Avoid issues with transparency
    });

    particleSystem = new THREE.Points(particleGeometry, particleMaterial);
    scene.add(particleSystem);
    // No need to assign to 'particles' anymore, just use particleSystem
    return particleSystem;
}

export function updateParticles(elapsedTime) {
    if (particleSystem) {
        // Subtle drifting motion for dust motes
        const positions = particleSystem.geometry.attributes.position;
        const count = positions.count;

        for (let i = 0; i < count; i++) {
            // Example: Slow upward and sideways drift
            let y = positions.getY(i);
            y += 0.001 + Math.sin(elapsedTime * 0.1 + positions.getX(i) * 0.01) * 0.0005; // Gentle bobbing and upward drift
            
            // Wrap particles around if they go too high
            if (y > 25) {
                y = 1; // Reset near the bottom
            }
            positions.setY(i, y);
        }
        positions.needsUpdate = true;
    }
}