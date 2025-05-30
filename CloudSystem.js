import * as THREE from 'three';
import { mergeGeometries } from 'BufferGeometryUtils';
const CLOUD_COUNT = 15;
const CLOUD_ALTITUDE_MIN = 80;
const CLOUD_ALTITUDE_MAX = 120;
const CLOUD_SPREAD_XZ = 300; // How far clouds spread horizontally
const BASE_CLOUD_DRIFT_SPEED = 0.02; // Base speed for X-axis
const CLOUD_DRIFT_SPEED_VARIATION = 0.005; // How much X-speed can vary
const BASE_CLOUD_DRIFT_SPEED_Z = 0.003; // Base speed for Z-axis (slower for meandering)
const CLOUD_DRIFT_SPEED_VARIATION_Z = 0.002; // How much Z-speed can vary
let clouds = []; // Will store objects like { mesh: cloudMesh, speedX: individualSpeedX, speedZ: individualSpeedZ }
let cloudGroup; // This group will contain all cloud meshes and will be rotated
const GLOBAL_ROTATION_SPEED_Y = 0.00005; // Very slow rotation
function createCloudGeometry() {
    const numPuffs = THREE.MathUtils.randInt(4, 8); // Number of smaller shapes to combine
    const puffGeometries = [];
    const basePuffRadius = 5;
    for (let i = 0; i < numPuffs; i++) {
        // Use Icosahedron for a slightly more irregular, low-poly look than a sphere
        const puffRadius = THREE.MathUtils.randFloat(basePuffRadius * 0.5, basePuffRadius * 1.2);
        const puffGeo = new THREE.IcosahedronGeometry(puffRadius, 0); // Detail level 0 for low-poly
        // Randomly position and slightly rotate each puff
        const puff = new THREE.Mesh(puffGeo); // Temporary mesh for transformation
        puff.position.set(
            THREE.MathUtils.randFloatSpread(basePuffRadius * 1.5), // Spread puffs out a bit
            THREE.MathUtils.randFloatSpread(basePuffRadius * 0.8),
            THREE.MathUtils.randFloatSpread(basePuffRadius * 1.5)
        );
        puff.rotation.set(
            Math.random() * Math.PI,
            Math.random() * Math.PI,
            Math.random() * Math.PI
        );
        puff.updateMatrix(); // Apply transformations
        // Add the transformed geometry to the list
        puffGeometries.push(puffGeo.clone().applyMatrix4(puff.matrix));
    }
    if (puffGeometries.length === 0) { // Safety check
        return new THREE.SphereGeometry(10, 5, 5); // Fallback
    }
    // Merge all puff geometries into a single cloud geometry
    const mergedCloudGeo = mergeGeometries(puffGeometries, false);
    if (!mergedCloudGeo) { // Handle potential merge failure
        console.warn("Cloud geometry merge failed, using fallback.");
        return new THREE.SphereGeometry(10, 5, 5);
    }
    
    mergedCloudGeo.computeVertexNormals(); // Important for lighting
    // Overall scale for the entire cloud cluster
    const overallScale = THREE.MathUtils.randFloat(0.9, 1.7);
    mergedCloudGeo.scale(overallScale, overallScale * THREE.MathUtils.randFloat(0.7, 1.1), overallScale);
    return mergedCloudGeo;
}

const cloudMaterial = new THREE.MeshStandardMaterial({
    color: 0xffffff,
    roughness: 0.9,
    flatShading: true, // Gives a nice low-poly look
    transparent: true,
    opacity: 0.85,
});

export function initClouds(scene) {
    cloudGroup = new THREE.Group();
    scene.add(cloudGroup);
    for (let i = 0; i < CLOUD_COUNT; i++) {
        const geometry = createCloudGeometry(); 
        const cloud = new THREE.Mesh(geometry, cloudMaterial);
        cloud.position.x = THREE.MathUtils.randFloatSpread(CLOUD_SPREAD_XZ);
        cloud.position.y = THREE.MathUtils.randFloat(CLOUD_ALTITUDE_MIN, CLOUD_ALTITUDE_MAX);
        cloud.position.z = THREE.MathUtils.randFloatSpread(CLOUD_SPREAD_XZ);
        
        cloud.rotation.y = Math.random() * Math.PI * 2;
        cloud.castShadow = false;
        cloud.receiveShadow = false; 
        cloudGroup.add(cloud); // Add cloud to the group instead of the scene directly
        
        const individualDriftSpeedX = BASE_CLOUD_DRIFT_SPEED + THREE.MathUtils.randFloatSpread(CLOUD_DRIFT_SPEED_VARIATION * 2);
        const individualDriftSpeedZ = BASE_CLOUD_DRIFT_SPEED_Z + THREE.MathUtils.randFloatSpread(CLOUD_DRIFT_SPEED_VARIATION_Z * 2);
        
        clouds.push({ mesh: cloud, speedX: individualDriftSpeedX, speedZ: individualDriftSpeedZ });
    }
}
export function updateClouds() {
    if (cloudGroup) {
        cloudGroup.rotation.y += GLOBAL_ROTATION_SPEED_Y; // Rotate the entire cloud layer slowly
    }
    clouds.forEach(cloudObj => {
        const cloudMesh = cloudObj.mesh;
        
        // Individual cloud drift (relative to the rotating group)
        // To make drift independent of group rotation, we'd need to transform speeds or apply world-space movement.
        // For now, simple local drift is fine and contributes to the swirling effect.
        cloudMesh.position.x += cloudObj.speedX; 
        cloudMesh.position.z += cloudObj.speedZ;
        // Convert cloud's world position for wrapping logic, as its local position doesn't reflect group rotation
        const worldPosition = new THREE.Vector3();
        cloudMesh.getWorldPosition(worldPosition);
        // Wrap around logic needs to consider the cloud's world position
        // and then re-position it within the group's local space.
        // This gets a bit more complex because the group is rotating.
        // A simpler approach for now: if a cloud gets too far from the group's origin in world space,
        // reset its local position to the other side.
        const distSq = worldPosition.x * worldPosition.x + worldPosition.z * worldPosition.z;
        const wrapDist = CLOUD_SPREAD_XZ / 1.8; // A bit less than full spread to keep them roughly centered
        if (distSq > (wrapDist + 50) * (wrapDist + 50) ) {
            // Reposition the cloud on the opposite side within the group's local coordinates
            // This is a simplified wrapping, more precise logic would involve projecting back into group space.
            cloudMesh.position.x = THREE.MathUtils.randFloatSpread(CLOUD_SPREAD_XZ * 0.8); // Keep them somewhat centered
            cloudMesh.position.z = THREE.MathUtils.randFloatSpread(CLOUD_SPREAD_XZ * 0.8);
            cloudMesh.position.y = THREE.MathUtils.randFloat(CLOUD_ALTITUDE_MIN, CLOUD_ALTITUDE_MAX); // Reset altitude
            
            // Reset local X, Z relative to group if they go too far due to individual drift + group rotation
            // The local positions will still move due to individual drift.
            // The 'wrapDist' effectively determines how far they can drift before being pulled back.
            // A more robust solution would be to handle wrapping based on their position relative to the group's edges.
        }
        // The old per-axis wrapping logic is less effective with group rotation.
        // The distance-based check above is a simpler catch-all for now.
        // If more precise boundary wrapping is needed with rotation, it's more involved.
    });
}