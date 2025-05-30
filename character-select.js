document.addEventListener('DOMContentLoaded', () => {
    const welcomeUserText = document.getElementById('welcome-user');
    const characterListContainer = document.getElementById('character-list');
    const createNewCharacterButton = document.getElementById('create-new-character-button');
    const logoutLink = document.getElementById('logout-from-select');
    const noCharactersMessage = document.getElementById('no-characters-message');
    let currentUsername = null;
    let confirmationModal = null;
    let modalMessageElement = null;
    let modalConfirmButton = null;
    let modalCancelButton = null;
    let modalEscapeHandler = null; // To keep track of the bound escape handler
    try {
        currentUsername = sessionStorage.getItem('username');
        if (currentUsername && welcomeUserText) {
            welcomeUserText.textContent = `Welcome, ${currentUsername}! Manage your heroes below.`;
        } else if (welcomeUserText) {
            welcomeUserText.textContent = 'Welcome, Player! Manage your heroes below.';
            // If no username, should ideally redirect to login, but for now, just show generic.
        }
    } catch (e) {
        console.error('Error accessing sessionStorage for username:', e);
        if (welcomeUserText) {
            welcomeUserText.textContent = 'Error loading user data. Manage your heroes below.';
        }
    }
    function ensureConfirmationModal() {
        if (!confirmationModal) {
            confirmationModal = document.createElement('div');
            confirmationModal.id = 'confirmation-modal';
            confirmationModal.classList.add('modal-overlay');
            const modalContent = document.createElement('div');
            modalContent.classList.add('modal-content');
            modalMessageElement = document.createElement('p');
            modalMessageElement.id = 'modal-message';
            const modalActions = document.createElement('div');
            modalActions.classList.add('modal-actions');
            modalConfirmButton = document.createElement('button');
            modalConfirmButton.id = 'modal-confirm-button';
            modalConfirmButton.classList.add('modal-button', 'confirm');
            modalConfirmButton.textContent = 'Confirm';
            modalCancelButton = document.createElement('button');
            modalCancelButton.id = 'modal-cancel-button';
            modalCancelButton.classList.add('modal-button', 'cancel');
            modalCancelButton.textContent = 'Cancel';
            modalActions.appendChild(modalConfirmButton);
            modalActions.appendChild(modalCancelButton);
            modalContent.appendChild(modalMessageElement);
            modalContent.appendChild(modalActions);
            confirmationModal.appendChild(modalContent);
            document.body.appendChild(confirmationModal);
        }
    }
    function showConfirmationModal(message, onConfirm, onCancel) {
        ensureConfirmationModal();
        modalMessageElement.textContent = message;
        // Re-create buttons or re-attach listeners to ensure they are fresh
        const newConfirmButton = modalConfirmButton.cloneNode(true);
        modalConfirmButton.parentNode.replaceChild(newConfirmButton, modalConfirmButton);
        modalConfirmButton = newConfirmButton;
        const newCancelButton = modalCancelButton.cloneNode(true);
        modalCancelButton.parentNode.replaceChild(newCancelButton, modalCancelButton);
        modalCancelButton = newCancelButton;
        const hideModalAndCleanup = () => {
            confirmationModal.classList.remove('visible');
            if (modalEscapeHandler) {
                document.removeEventListener('keydown', modalEscapeHandler);
                modalEscapeHandler = null;
            }
        };
        const confirmHandler = () => {
            hideModalAndCleanup();
            onConfirm();
        };
        const cancelHandler = () => {
            hideModalAndCleanup();
            if (onCancel) onCancel();
        };
        modalConfirmButton.addEventListener('click', confirmHandler, { once: true });
        modalCancelButton.addEventListener('click', cancelHandler, { once: true });
        modalEscapeHandler = (event) => {
            if (event.key === 'Escape') {
                cancelHandler(); // This will call hideModalAndCleanup
            }
        };
        document.addEventListener('keydown', modalEscapeHandler);
        confirmationModal.classList.add('visible');
    }
    function loadCharacters() {
        if (!currentUsername || !characterListContainer) return;
        characterListContainer.innerHTML = ''; // Clear previous list items
        try {
            const userCharacters = JSON.parse(localStorage.getItem(`characters_${currentUsername}`)) || [];
            if (userCharacters.length === 0) {
                if (noCharactersMessage) noCharactersMessage.style.display = 'block';
            } else {
                if (noCharactersMessage) noCharactersMessage.style.display = 'none';
                const factionDescriptions = {
                    humanoid: "United by balance, order, and reverence for nature.",
                    ai_cyborg_alien: "Driven by technological supremacy and cold logic.",
                    bugganes: "Revering primal forces, chaos, and strength.",
                    ethereal: "Seeking balance and power in the celestial realms.",
                    wendigo: "Thriving on fear, corruption, and dark magic."
                };
                const factionIconPlaceholders = {
                    humanoid: "H",
                    ai_cyborg_alien: "A",
                    bugganes: "B",
                    ethereal: "E",
                    wendigo: "W",
                    unknown: "?"
                };
                const subFactionDisplayNames = { // For displaying full sub-faction names
                    humanoid: { wardens: "Wardens of Gaia", sentinels: "Sentinels of Aethel" },
                    ai_cyborg_alien: { cyb_core: "Cybernetic Core", xeno_garde: "Xeno-Garde Prime" },
                    bugganes: { reavers: "Primal Reavers", shamans: "Spirit-Bound Shamans" },
                    ethereal: { lumina: "Lumina Ascendants", umbra: "Umbra Weavers" },
                    wendigo: { stalkers: "Night Stalkers", corruptors: "Soul Corruptors" }
                };
                userCharacters.forEach(character => {
                    const charItem = document.createElement('div');
                    charItem.classList.add('character-item');
                    const factionKey = character.faction ? character.faction.toLowerCase() : 'unknown';
                    const description = factionDescriptions[factionKey] || "A mysterious warrior of their faction.";
                    const factionTag = character.faction ? character.faction.replace(/_/g, ' ').toUpperCase() : 'UNKNOWN';
                    const iconContent = factionIconPlaceholders[factionKey] || "?";
                    let subFactionHTML = '';
                    if (character.subFaction) {
                        const mainFactionKeyForSub = character.faction ? character.faction.toLowerCase() : null;
                        let subFactionName = character.subFaction.replace(/_/g, ' ').replace(/\b\w/g, l => l.toUpperCase()); // Fallback name
                        if (mainFactionKeyForSub && subFactionDisplayNames[mainFactionKeyForSub] && subFactionDisplayNames[mainFactionKeyForSub][character.subFaction]) {
                            subFactionName = subFactionDisplayNames[mainFactionKeyForSub][character.subFaction];
                        }
                        subFactionHTML = `<p class="character-sub-faction">Sub-Faction: ${subFactionName}</p>`;
                    }
                    charItem.innerHTML = `
                        <div class="character-presentation">
                            <div class="character-faction-icon">${iconContent}</div>
                            <div class="character-info-block">
                                <span class="character-name">${character.name}</span>
                                <p class="character-faction-description">${description}</p>
                                ${subFactionHTML}
                            </div>
                        </div>
                        <span class="character-faction">${factionTag}</span>
                        <button class="character-delete-button" data-character-name="${character.name}" title="Delete ${character.name}">X</button>
                    `;
                    // Event listener for selecting the character (main item click)
                    charItem.addEventListener('click', (event) => {
                        // Prevent character selection if the delete button itself was clicked
                        if (event.target.classList.contains('character-delete-button')) {
                            return;
                        }
                        selectCharacter(character);
                    });
                    // Event listener for the delete button
                    const deleteButton = charItem.querySelector('.character-delete-button');
                    if (deleteButton) {
                        deleteButton.addEventListener('click', (event) => {
                            event.stopPropagation(); // Prevent the charItem click event
                            deleteCharacter(character.name);
                        });
                    }
                    characterListContainer.appendChild(charItem);
                });
            }
        } catch (e) {
            console.error('Error loading characters from localStorage:', e);
            if (noCharactersMessage) {
                noCharactersMessage.textContent = 'Error loading characters. Please try refreshing.';
                noCharactersMessage.style.display = 'block';
            }
        }
    }
    function selectCharacter(character) { // Now takes the whole character object
        console.log(`Selected character: ${character.name}, Faction: ${character.faction}, Sub-Faction: ${character.subFaction || 'N/A'}`);
        try {
            sessionStorage.setItem('characterName', character.name);
            sessionStorage.setItem('characterFaction', character.faction);
            if (character.subFaction) {
                sessionStorage.setItem('characterSubFaction', character.subFaction);
            } else {
                sessionStorage.removeItem('characterSubFaction'); // Clear if no sub-faction
            }
            // Username is already in sessionStorage from login
            window.location.href = 'index.html';
        } catch (e) {
            console.error('Failed to set selected character in sessionStorage:', e);
            alert('There was an error selecting this character. Please try again.');
        }
    }
    function deleteCharacter(characterName) {
        if (!currentUsername) {
            alert("Error: No active user session. Cannot delete character.");
            return;
        }
        showConfirmationModal(
            `Are you sure you want to delete the character "${characterName}"? This action cannot be undone.`,
            () => { // onConfirm callback
                try {
                    let userCharacters = JSON.parse(localStorage.getItem(`characters_${currentUsername}`)) || [];
                    const initialCount = userCharacters.length;
                    const lowerCaseCharacterName = characterName.toLowerCase();
                    userCharacters = userCharacters.filter(char => char.name.toLowerCase() !== lowerCaseCharacterName);
                    if (userCharacters.length < initialCount) {
                        localStorage.setItem(`characters_${currentUsername}`, JSON.stringify(userCharacters));
                        console.log(`Character "${characterName}" (matched as "${lowerCaseCharacterName}") deleted for user "${currentUsername}".`);
                        const activeCharNameFromSession = sessionStorage.getItem('characterName');
                        const lowerCaseActiveCharName = activeCharNameFromSession ? activeCharNameFromSession.toLowerCase() : null;
                        if (lowerCaseActiveCharName === lowerCaseCharacterName) {
                            sessionStorage.removeItem('characterName');
                            sessionStorage.removeItem('characterFaction');
                            sessionStorage.removeItem('characterSubFaction');
                            console.log('Active character session data cleared as it was deleted.');
                        }
                        loadCharacters(); // Refresh the list
                    } else {
                        console.warn(`Character "${characterName}" (matched as "${lowerCaseCharacterName}") not found for deletion, or no change in character count.`);
                        alert(`Could not find character "${characterName}" to delete. It might have already been removed or there was a data mismatch. Please refresh.`);
                    }
                } catch (e) {
                    console.error('Error during character deletion process:', e);
                    alert('An error occurred while trying to delete the character. This could be due to a storage access issue or data inconsistency. Please try refreshing. If the problem persists, contact support.');
                }
            },
            () => { // onCancel callback
                console.log(`Deletion of character "${characterName}" cancelled by user.`);
            }
        );
    }
    if (createNewCharacterButton) {
        createNewCharacterButton.addEventListener('click', () => {
            console.log('Redirecting to character creation page.');
            window.location.href = 'character-creation.html';
        });
    }
    
    if (logoutLink) {
        logoutLink.addEventListener('click', (e) => {
            e.preventDefault();
            try {
                sessionStorage.removeItem('isLoggedIn');
                sessionStorage.removeItem('username');
                // Potentially remove characterName and characterFaction if they are stale
                sessionStorage.removeItem('characterName');
                sessionStorage.removeItem('characterFaction');
                console.log('User logged out from character select. Redirecting to login page.');
            } catch (err) {
                console.error('Failed to clear sessionStorage during logout:', err);
            }
            window.location.href = 'login.html';
        });
    }

    // Initial load of characters
    loadCharacters(); 
});