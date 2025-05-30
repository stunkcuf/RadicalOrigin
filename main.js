import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { STLLoader } from 'three/addons/loaders/STLLoader.js';
import { EffectComposer, RenderPass, EffectPass, GodRaysEffect, KernelSize } from 'postprocessing';
import { WebGLCubeRenderTarget, CubeCamera } from 'three'; // Added CubeCamera imports
import { setupShatteredShores, animateWater as animateWaterFromShores } from 'ShatteredShores';
import { createDustMotes, updateParticles } from 'ParticleSystem';
import { initClouds, updateClouds } from 'CloudSystem';
import { initMobileControls, updateMobileJoystickState } from 'mobileControls';
// Immediately check login status
// Simplified login check and script halting mechanism
let IS_USER_LOGGED_IN = false; // Default to not logged in
try {
    const loggedInStatus = sessionStorage.getItem('isLoggedIn');
    if (loggedInStatus === 'true') {
        IS_USER_LOGGED_IN = true;
        const username = sessionStorage.getItem('username');
        if (username) {
            console.log(`User "${username}" is logged in.`);
        } else {
            // This case is handled by setupUserInterface's fallback logic if username is missing.
            console.warn('User is logged in, but username not found in sessionStorage.');
        }
    }
    // If loggedInStatus is not 'true' or null, IS_USER_LOGGED_IN remains false.
} catch (e) {
    console.error('Error accessing sessionStorage during login check (e.g., cookies disabled, private browsing):', e);
    // Treat sessionStorage access failure as "not logged in" for safety, leading to redirect.
    IS_USER_LOGGED_IN = false; 
    // An alert could be added here, but the redirect + throw below handles halting.
    // alert('Could not verify login status due to a browser storage issue. Please ensure cookies/site data are enabled.');
}
if (!IS_USER_LOGGED_IN) {
    console.log('User not logged in or session error occurred, redirecting to login.html.');
    window.location.href = 'login.html';
    // Throw an error to halt further execution of this module script.
    // This ensures init() and other game logic does not run.
    throw new Error('Redirecting to login; main.js execution halted.');
}
// If script execution reaches here, the user is considered logged in and sessionStorage was accessible.
// The original main.js content (variable declarations, function definitions like init(), animate(), etc.)
// continues from here. The next line in the original file was line 36: 'let scene, camera, renderer, controls, composer;'
let scene, camera, renderer, controls, composer;
let gameContainer;
let waterMesh;
let sunMesh; // For God Rays
let cyborgMesh = null; // To store the loaded cyborg model
let clock = new THREE.Clock(); // Clock for animations like particles
let cubeCamera, cubeRenderTarget; // For water reflections
const keysPressed = {}; // To track active keys for movement
const MOVE_SPEED = 0.3; // Increased speed for forward/backward movement
const ROTATION_SPEED = 0.035; // Speed for turning left/right
let gameMenuModal, menuResumeButton, menuSettingsButton, menuLogoutButton, menuCharacterSelectButton, menuSettingsPanel, volumeSlider, volumeValueLabel, graphicsQualityButton;
let isMenuOpen = false;
let areSettingsVisible = false; // To track if the settings panel within the menu is open
const GRAPHICS_QUALITY_LEVELS = ['Low', 'Medium', 'High'];
let currentGraphicsQualityIndex = 1; // Default to Medium
function init() {
    gameContainer = document.getElementById('game-container');
    if (!gameContainer) {
        console.error('Critical Error: Game container #game-container not found in HTML. Aborting initialization.');
        // Attempt to hide loading screen elements even on failure, if they exist and to prevent them from overlaying the error.
        const loadingScreenLogoElem = document.querySelector('.Logo');
        const loadingScreenTextElem = document.querySelector('.LoadingText');
        if (loadingScreenLogoElem) loadingScreenLogoElem.style.display = 'none';
        if (loadingScreenTextElem) loadingScreenTextElem.style.display = 'none';
        
        // Display a user-friendly error message directly in the body
        document.body.style.backgroundColor = '#1a1a1a'; // Ensure body bg for message visibility
        document.body.innerHTML = '<div style="color: #e0e0e0; background-color: #2c3e50; border: 1px solid #34495e; border-radius: 10px; padding: 30px; text-align:center; margin: 50px auto; width: 90%; max-width: 700px; font-family: &quot;Source Code Pro&quot;, &quot;Montserrat&quot;, sans-serif; font-size: 1.1em; box-shadow: 0 6px 25px rgba(0,0,0,0.3); line-height: 1.7;">' +
                                    '<h2 style="color: #e74c3c; margin-top:0; margin-bottom: 15px; font-size: 1.5em; border-bottom: 1px solid #4a6178; padding-bottom:10px;">🚧 Initialization Error 🚧</h2>' +
                                    '<p style="margin-bottom:10px;">The Shattered Shores couldn&apos;t be loaded because a vital part of the page structure (the main game area) is missing.</p>' +
                                    '<p style="margin-bottom:20px;">This typically indicates an issue with the HTML setup, or the script is running before the page is fully ready.</p>' +
                                    '<p style="font-size:0.9em; color: #bdc3c7;"><em>(Technical detail: The HTML element with ID <code>#game-container</code> was not found in the document.)</em></p>' +
                                  '</div>';
        return; // Crucial: Stop further execution of init()
    }
    // --- Crucial: Hide loading screen elements FIRST ---
    // This ensures that even if Three.js setup fails later, the loading screen is gone.
    const loadingScreenLogo = document.querySelector('.Logo');
    const loadingScreenText = document.querySelector('.LoadingText');
    if (loadingScreenLogo) loadingScreenLogo.style.display = 'none';
    if (loadingScreenText) loadingScreenText.style.display = 'none';
    
    // Adjust body styles that were for centering loading screen
    document.body.style.display = 'block'; // Remove flex layout
    document.body.style.alignItems = '';
    document.body.style.justifyContent = '';
    document.body.style.flexDirection = '';
    // Make game container visible before heavy Three.js setup
    gameContainer.style.opacity = '1'; 
    // We can add a transition later if needed, but for debugging, direct visibility is good.
    // gameContainer.style.transition = 'opacity 0.8s ease-in-out';
    // --- Now proceed with Three.js setup ---
    // Scene
    scene = new THREE.Scene();
    // Background and fog will be set by setupShatteredShores
    // Camera
    camera = new THREE.PerspectiveCamera(75, window.innerWidth / window.innerHeight, 0.1, 1000); // Reset near/far planes
    camera.position.set(0, 3, 10); // Closer initial view of the model on the ground
    camera.lookAt(0, 1, 0); // Look at a point slightly above the ground
    // Renderer
    renderer = new THREE.WebGLRenderer({ antialias: true });
    renderer.setSize(window.innerWidth, window.innerHeight);
    renderer.setPixelRatio(window.devicePixelRatio);
    renderer.shadowMap.enabled = true;
    renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    renderer.toneMapping = THREE.ACESFilmicToneMapping; // Add tone mapping
    renderer.toneMappingExposure = 0.6; // Adjust exposure for Sky
    gameContainer.appendChild(renderer.domElement);
    // OrbitControls for easy navigation during development
    controls = new OrbitControls(camera, renderer.domElement);
    if (controls) {
        controls.enableDamping = true; 
        controls.dampingFactor = 0.05;
        controls.screenSpacePanning = false;
        controls.minDistance = 1; 
        controls.maxDistance = 100; 
        controls.maxPolarAngle = Math.PI / 2 - 0.05; // Prevent camera from going below ground
        controls.target.set(0, 1, 0); // Target a point slightly above the ground
    }
    // Setup Lighting (initial lights that ShatteredShores can adjust)
    const ambientLight = new THREE.AmbientLight(0xffffff, 0.5); // Base ambient light
    scene.add(ambientLight);
    const directionalLight = new THREE.DirectionalLight(0xffffff, 1.0); // Main sun light
    directionalLight.position.set(10, 30, 20);
    scene.add(directionalLight);
    // Setup the Shattered Shores environment
    const shores = setupShatteredShores(scene); // This could be a source of error if skybox fails
    if (shores && shores.water) {
        waterMesh = shores.water; // Store the water mesh
    } else {
        console.warn("Shattered Shores setup did not return expected structure or water mesh.");
    }
    // Setup CubeCamera for water reflections
    if (waterMesh) {
        cubeRenderTarget = new THREE.WebGLCubeRenderTarget(256, {
            format: THREE.RGBAFormat,
            generateMipmaps: true,
            minFilter: THREE.LinearMipmapLinearFilter,
            encoding: THREE.sRGBEncoding // Match renderer encoding if set
        });
        cubeCamera = new CubeCamera(0.1, 1000, cubeRenderTarget);
        // Position the cube camera at the water level for now
        // This could be updated dynamically, e.g., to camera position
        cubeCamera.position.set(0, waterMesh.position.y + 0.1, 0); 
        // scene.add(cubeCamera); // CubeCamera doesn't strictly need to be added if manually updated
        waterMesh.material.envMap = cubeRenderTarget.texture;
        waterMesh.material.needsUpdate = true;
    }
    // Load Cyborg Warrior model
    loadCyborgWarrior(scene);
    // Create dust motes with initial quality
    createDustMotes(scene, GRAPHICS_QUALITY_LEVELS[currentGraphicsQualityIndex]);
    // Initialize Clouds
    initClouds(scene);
    // Create Sun Mesh for God Rays
    // Position it where the directional light is (as set in ShatteredShores)
    sunMesh = new THREE.Mesh(
        new THREE.SphereGeometry(2, 16, 16), // Smaller, less detailed sphere
        new THREE.MeshBasicMaterial({ color: 0xffffff, fog: false }) // Bright, not affected by fog
    );
    // sunMesh.position.set(20, 50, 30); // This will now be set based on the scene's directional light
    sunMesh.name = "SunMeshForGodRays";
    scene.add(sunMesh);
    // Setup Postprocessing
    composer = new EffectComposer(renderer);
    composer.addPass(new RenderPass(scene, camera));
    const godRaysEffect = new GodRaysEffect(camera, sunMesh, {
        kernelSize: KernelSize.SMALL, // Keep kernel small for performance
        density: 0.6,      // Slightly less dense
        decay: 0.92,       // Rays fade a bit quicker
        weight: 0.2,       // Less overall intensity
        exposure: 0.25,    // Less bright/blown out
        samples: 30,       // Reduce samples slightly for performance, adjust if quality drops too much
        blur: true         // Enable slight blur for softer rays
    });
    const effectPass = new EffectPass(camera, godRaysEffect);
    composer.addPass(effectPass);
    
    // The loading screen elements are already handled above.
    // The gameContainer opacity is also handled.
    window.addEventListener('resize', onWindowResize, false);
    
    // Keyboard event listeners for movement
    document.addEventListener('keydown', (event) => {
        keysPressed[event.key.toLowerCase()] = true;
    });
    document.addEventListener('keyup', (event) => {
        keysPressed[event.key.toLowerCase()] = false;
    });
    initMobileControls(); // Initialize mobile controls UI
    setupUserInterface(); // Setup username display and logout button
    setupGameMenu(); // Setup game menu modal and interactions
    animate();
}
function logoutUser() {
    try {
        sessionStorage.removeItem('isLoggedIn');
        sessionStorage.removeItem('username');
        console.log('User logged out. Redirecting to login page.');
    } catch (e) {
        console.error('Failed to clear sessionStorage:', e);
    }
    window.location.href = 'login.html';
}
function setupUserInterface() {
    const characterNameDisplay = document.getElementById('username-display'); // Re-purposing this element
    // const logoutButton = document.getElementById('logout-button'); // This button is now removed from HTML
    if (characterNameDisplay) {
        try {
            const characterName = sessionStorage.getItem('characterName');
            // Faction and SubFaction are not displayed in the top bar as per request.
            // const characterFaction = sessionStorage.getItem('characterFaction');
            // const characterSubFaction = sessionStorage.getItem('characterSubFaction');
            let displayText = 'Character: Unknown'; // Default if no character name
            if (characterName) {
                displayText = `Character: ${characterName}`;
            }
            
            characterNameDisplay.textContent = displayText;
            // Keep console logs for faction and sub-faction for debugging if needed
            const characterFaction = sessionStorage.getItem('characterFaction');
            if (characterFaction) {
                console.log(`Character Faction (active in game): ${characterFaction}`);
            } else {
                console.log('Character Faction (active in game): Not set or not found.');
            }
            const characterSubFaction = sessionStorage.getItem('characterSubFaction');
            if (characterSubFaction) {
                console.log(`Character Sub-Faction (active in game): ${characterSubFaction}`);
            } else {
                console.log('Character Sub-Faction (active in game): Not set or not found.');
            }
        } catch (e) {
            console.error('Failed to get character details from sessionStorage:', e);
            characterNameDisplay.textContent = 'Character: Error';
        }
    }
    // The top-bar logout button and its event listener are removed.
    // The in-menu logout button is handled by setupGameMenu().
}
function setupGameMenu() {
    gameMenuModal = document.getElementById('game-menu-modal');
    menuResumeButton = document.getElementById('menu-resume-button');
    menuSettingsButton = document.getElementById('menu-settings-button');
    menuLogoutButton = document.getElementById('menu-logout-button'); // Menu logout button
    menuCharacterSelectButton = document.getElementById('menu-character-select-button'); // New button
    menuSettingsPanel = document.getElementById('menu-settings-panel');
    volumeSlider = document.getElementById('volume-slider');
    volumeValueLabel = document.getElementById('volume-value-label');
    graphicsQualityButton = document.getElementById('graphics-quality-button');
    if (!gameMenuModal || !menuResumeButton || !menuSettingsButton || !menuLogoutButton || !menuCharacterSelectButton ||
        !menuSettingsPanel || !volumeSlider || !volumeValueLabel || !graphicsQualityButton) {
        console.error('One or more game menu, settings, or character select elements not found in the DOM.');
        return;
    }
    menuResumeButton.addEventListener('click', toggleMenu);
    menuLogoutButton.addEventListener('click', logoutUser);
    menuCharacterSelectButton.addEventListener('click', () => {
        window.location.href = 'character-select.html';
    });
    
    menuSettingsButton.addEventListener('click', toggleSettingsPanel);
    volumeSlider.addEventListener('input', (event) => {
        const volumeValue = event.target.value;
        if(volumeValueLabel) {
            volumeValueLabel.textContent = volumeValue;
        }
        console.log(`Master Volume changed to: ${volumeValue}%`);
        // Actual audio adjustment logic will go here in a future step
        // e.g., setMasterVolume(volumeValue / 100);
    });
    graphicsQualityButton.textContent = `Graphics: ${GRAPHICS_QUALITY_LEVELS[currentGraphicsQualityIndex]}`;
    graphicsQualityButton.addEventListener('click', () => {
        currentGraphicsQualityIndex = (currentGraphicsQualityIndex + 1) % GRAPHICS_QUALITY_LEVELS.length;
        const newQuality = GRAPHICS_QUALITY_LEVELS[currentGraphicsQualityIndex];
        graphicsQualityButton.textContent = `Graphics: ${newQuality}`;
        console.log(`Graphics quality set to: ${newQuality}`);
        applyGraphicsQuality(newQuality);
    });
    document.addEventListener('keydown', (event) => {
        if (event.key === 'Escape') {
            toggleMenu();
        }
    });
}
function toggleMenu() {
    isMenuOpen = !isMenuOpen;
    if (gameMenuModal) {
        gameMenuModal.style.display = isMenuOpen ? 'flex' : 'none';
    }
    // If menu is closing, also hide settings panel
    if (!isMenuOpen && areSettingsVisible) {
        toggleSettingsPanel(); // This will set areSettingsVisible to false and hide panel
    }
    console.log('Menu toggled. Is open:', isMenuOpen);
    
    if (controls) {
        controls.enabled = !isMenuOpen;
    }
    
    if (isMenuOpen && document.pointerLockElement) {
        document.exitPointerLock();
    }
}
function toggleSettingsPanel() {
    areSettingsVisible = !areSettingsVisible;
    if (menuSettingsPanel) {
        menuSettingsPanel.style.display = areSettingsVisible ? 'block' : 'none';
    }
    console.log('Settings panel toggled. Is visible:', areSettingsVisible);
}
function applyGraphicsQuality(quality) {
    // Shadow Map Quality
    const light = scene.getObjectByProperty('type', 'DirectionalLight');
    if (light && light.shadow) {
        let shadowMapSize = 1024; // Default to Medium
        switch (quality.toLowerCase()) {
            case 'low':
                shadowMapSize = 512;
                break;
            case 'medium':
                shadowMapSize = 1024;
                break;
            case 'high':
                shadowMapSize = 2048;
                break;
            default:
                console.warn(`Unknown graphics quality for shadows: ${quality}. Defaulting to Medium.`);
                shadowMapSize = 1024;
        }
        if (light.shadow.mapSize.width !== shadowMapSize || light.shadow.mapSize.height !== shadowMapSize) {
            light.shadow.mapSize.width = shadowMapSize;
            light.shadow.mapSize.height = shadowMapSize;
            if (light.shadow.map) {
                light.shadow.map.dispose();
                light.shadow.map = null;
            }
            console.log(`Shadow map resolution set to ${shadowMapSize}x${shadowMapSize} for ${quality} quality.`);
        } else {
            console.log(`Shadow map resolution already at ${shadowMapSize}x${shadowMapSize} for ${quality} quality. No change needed.`);
        }
    } else {
        console.warn('Directional light or its shadow component not found. Cannot adjust shadow quality.');
    }
    // Post-processing Effects (GodRays)
    if (composer && composer.passes) {
        // Find the EffectPass that contains GodRaysEffect
        // This assumes GodRaysEffect is in its own EffectPass or the first effect in a combined pass.
        const godRaysPass = composer.passes.find(pass => 
            pass instanceof EffectPass && 
            pass.effects.some(effect => effect instanceof GodRaysEffect)
        );
        if (godRaysPass) {
            const enableGodRays = quality.toLowerCase() !== 'low';
            if (godRaysPass.enabled !== enableGodRays) {
                godRaysPass.enabled = enableGodRays;
                console.log(`GodRays effect ${enableGodRays ? 'enabled' : 'disabled'} for ${quality} quality.`);
            } else {
                console.log(`GodRays effect already ${enableGodRays ? 'enabled' : 'disabled'} for ${quality} quality. No change needed.`);
            }
        } else {
            console.warn('GodRaysEffect pass not found in composer. Cannot toggle effect.');
        }
    } else {
        console.warn('EffectComposer not available. Cannot toggle GodRays effect.');
    }
    // Water Reflection Quality
    if (cubeRenderTarget && waterMesh && waterMesh.material) {
        let reflectionSize = 256; // Default to Medium
        switch (quality.toLowerCase()) {
            case 'low':
                reflectionSize = 128;
                break;
            case 'medium':
                reflectionSize = 256;
                break;
            case 'high':
                reflectionSize = 512;
                break;
            default:
                console.warn(`Unknown graphics quality for reflections: ${quality}. Defaulting to Medium.`);
                reflectionSize = 256;
        }
        if (cubeRenderTarget.width !== reflectionSize || cubeRenderTarget.height !== reflectionSize) {
            cubeRenderTarget.setSize(reflectionSize, reflectionSize);
            // The envMap is already cubeRenderTarget.texture, so it will use the new size automatically.
            // waterMesh.material.needsUpdate = true; // May not be strictly necessary as texture content changes, not texture object itself
            console.log(`Water reflection resolution set to ${reflectionSize}x${reflectionSize} for ${quality} quality.`);
        } else {
            console.log(`Water reflection resolution already at ${reflectionSize}x${reflectionSize} for ${quality} quality. No change needed.`);
        }
    } else {
        console.warn('CubeRenderTarget or WaterMesh not available. Cannot adjust water reflection quality.');
    }
    // Pixel Ratio
    if (renderer && composer) {
        let targetPixelRatio = window.devicePixelRatio;
        switch (quality.toLowerCase()) {
            case 'low':
                // For low quality, reduce pixel ratio, but not below 1 to avoid excessive blur
                targetPixelRatio = Math.max(1, window.devicePixelRatio * 0.75); 
                break;
            case 'medium':
                targetPixelRatio = window.devicePixelRatio;
                break;
            case 'high':
                targetPixelRatio = window.devicePixelRatio; // Could be higher if super-sampling is desired & feasible
                break;
            default:
                console.warn(`Unknown graphics quality for pixel ratio: ${quality}. Defaulting to device PR.`);
                targetPixelRatio = window.devicePixelRatio;
        }
        if (renderer.getPixelRatio() !== targetPixelRatio) {
            renderer.setPixelRatio(targetPixelRatio);
            // Important: Update renderer and composer size after changing pixel ratio
            renderer.setSize(window.innerWidth, window.innerHeight);
            composer.setSize(window.innerWidth, window.innerHeight);
            console.log(`Pixel ratio set to ${targetPixelRatio.toFixed(2)} for ${quality} quality.`);
        } else {
            console.log(`Pixel ratio already at ${targetPixelRatio.toFixed(2)} for ${quality} quality. No change needed.`);
        }
    } else {
        console.warn('Renderer or Composer not available. Cannot adjust pixel ratio.');
    }
    // Particle System Quality
    if (scene) { // Ensure scene is available
        createDustMotes(scene, quality); // This will handle replacing existing particles
    } else {
        console.warn('Scene not available. Cannot adjust particle system quality.');
    }
}
function onWindowResize() {
    if (camera && renderer && composer) { // Combined and corrected the conditional
        camera.aspect = window.innerWidth / window.innerHeight;
        camera.updateProjectionMatrix();
        renderer.setSize(window.innerWidth, window.innerHeight);
        composer.setSize(window.innerWidth, window.innerHeight);
    }
}

// Removed lastTime and rotationSpeed as cube is gone
function animate() {
    requestAnimationFrame(animate);
    // Always get delta and elapsed time from the clock.
    // getDelta() will provide the time since the last call, even if that call was during a pause.
    const delta = clock.getDelta(); 
    const elapsedTime = clock.getElapsedTime();
    if (isMenuOpen) {
        // If menu is open, only render the scene (which includes the menu overlay)
        // and skip all game logic updates.
        if (composer) {
            composer.render(delta); // Pass delta to composer if it uses it (some effects might)
        } else if (renderer) {
            renderer.render(scene, camera);
        }
        return; // Skip the rest of the game logic
    }
    // --- Game logic updates (only run if menu is NOT open) ---
    // Update sunMesh position for GodRays to match the directional light from Sky
    const sceneDirectionalLight = scene.getObjectByProperty('type', 'DirectionalLight');
    if (sceneDirectionalLight && sunMesh) {
        sunMesh.position.copy(sceneDirectionalLight.position);
    }
    if (controls) { 
        controls.update(delta); // Pass delta to controls if it uses it (e.g., for damping)
    }
    // Update water reflections
    if (waterMesh && cubeCamera && renderer && scene) {
        waterMesh.visible = false; // Hide water for reflection pass
        
        const camWorldPos = new THREE.Vector3();
        camera.getWorldPosition(camWorldPos);
        cubeCamera.position.copy(camWorldPos);
        cubeCamera.position.y = waterMesh.position.y - (camWorldPos.y - waterMesh.position.y) + 0.1; // Reflect across water plane
        
        cubeCamera.update(renderer, scene);
        waterMesh.visible = true; // Show water again
    }
    updateParticles(elapsedTime); // Particles often use elapsedTime for continuous motion
    updateClouds(); // Clouds might use their own internal timing or elapsedTime
    if (waterMesh) {
        animateWaterFromShores(waterMesh, elapsedTime);
    }
    updateMobileJoystickState(keysPressed); 
    if (cyborgMesh) {
        // W key: Move forward
        if (keysPressed['w']) {
            cyborgMesh.position.x -= MOVE_SPEED * Math.sin(cyborgMesh.rotation.y);
            cyborgMesh.position.z -= MOVE_SPEED * Math.cos(cyborgMesh.rotation.y);
        }
        // S key: Move backward
        if (keysPressed['s']) {
            cyborgMesh.position.x += MOVE_SPEED * Math.sin(cyborgMesh.rotation.y);
            cyborgMesh.position.z += MOVE_SPEED * Math.cos(cyborgMesh.rotation.y);
        }
        // A key: Strafe left
        if (keysPressed['a']) {
            cyborgMesh.position.x -= MOVE_SPEED * Math.cos(cyborgMesh.rotation.y);
            cyborgMesh.position.z += MOVE_SPEED * Math.sin(cyborgMesh.rotation.y);
        }
        // D key: Strafe right
        if (keysPressed['d']) {
            cyborgMesh.position.x += MOVE_SPEED * Math.cos(cyborgMesh.rotation.y);
            cyborgMesh.position.z -= MOVE_SPEED * Math.sin(cyborgMesh.rotation.y);
        }
        // Q key: Rotate left
        if (keysPressed['q']) {
            cyborgMesh.rotation.y += ROTATION_SPEED;
        }
        // E key: Rotate right
        if (keysPressed['e']) {
            cyborgMesh.rotation.y -= ROTATION_SPEED;
        }
    }
    // Camera follow logic
    if (cyborgMesh && controls && controls.target) {
        const targetPosition = new THREE.Vector3();
        cyborgMesh.getWorldPosition(targetPosition);
        targetPosition.y += 1.0; 
        controls.target.lerp(targetPosition, 0.05); 
    }
    // Render the scene with postprocessing
    if (composer) {
        composer.render(delta);
    } else if (renderer) { // Fallback if composer isn't setup
        renderer.render(scene, camera);
    }
}
function loadCyborgWarrior(scene) {
    const loader = new STLLoader();
    const modelUrl = 'https://play.rosebud.ai/assets/Cyborg Warrior.stl?5jJD';
    loader.load(
        modelUrl,
        function (geometry) {
            const material = new THREE.MeshStandardMaterial({
                color: 0x7c8790, // A metallic blue-grey
                metalness: 0.9,
                roughness: 0.4,
            });
            const mesh = new THREE.Mesh(geometry, material);
            
            // --- Final Scale and Position ---
            // 1. Set final scale
            const finalScale = 2; 
            mesh.scale.set(finalScale, finalScale, finalScale);
            
            // 2. Set rotation (to stand upright)
            mesh.rotation.x = -Math.PI / 2; 
            
            // 3. Calculate position to stand on ground (ground is at y = -0.5)
            geometry.computeBoundingBox(); // Ensure bounding box is computed on original geometry
            const boundingBox = geometry.boundingBox;
            let yOffset = 0;
            if (boundingBox) {
                // Assuming the model is designed "Z-up" (its height is along its local Z-axis before rotation).
                // After rotating -PI/2 around X, its original Z-axis aligns with the world Y-axis.
                // So, its "feet" correspond to boundingBox.min.z in its original orientation.
                yOffset = -boundingBox.min.z * finalScale;
            } else {
                console.warn('Cyborg Warrior: Bounding box not available for precise Y positioning. May not stand correctly.');
            }
            // Water surface is at y = 0. Model's pivot is at its local origin.
            // We want the feet to be at y = 0.
            mesh.position.set(0, 0 + yOffset, 0); 
            
            mesh.castShadow = true;
            mesh.receiveShadow = false; 
            cyborgMesh = mesh; // Store the mesh for movement
            scene.add(cyborgMesh);
            
            console.log(`Cyborg Warrior loaded. Scale: ${finalScale}. Target feet Y: 0 (water level).`);
            if (boundingBox) {
                console.log(`  Original BBox min.z: ${boundingBox.min.z.toFixed(3)}, Calculated yOffset: ${yOffset.toFixed(3)}, Final mesh.position.y: ${mesh.position.y.toFixed(3)}`);
            }
        },
        (xhr) => { // onProgress callback
            console.log(`Cyborg Warrior: ${(xhr.loaded / xhr.total * 100)}% loaded`);
        },
        (error) => { // onError callback
            console.error('An error happened while loading the Cyborg Warrior:', error);
        }
    );
}
// Ensure DOM is ready before initializing
if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
} else {
    init();
}