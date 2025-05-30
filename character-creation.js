document.addEventListener('DOMContentLoaded', () => {
    const creationForm = document.getElementById('character-creation-form');
    const factionButtons = document.querySelectorAll('.faction-button');
    const subFactionSelectionContainer = document.getElementById('sub-faction-selection-container');
    const subFactionButtonsContainer = document.getElementById('sub-faction-buttons-container');
    let selectedFaction = null;
    let selectedSubFaction = null;
    const subFactionsData = {
        humanoid: [ // PAX
            { id: "wardens", name: "Wardens of Gaia" },
            { id: "sentinels", name: "Sentinels of Aethel" }
        ],
        ai_cyborg_alien: [ // U-X13
            { id: "cyb_core", name: "Cybernetic Core" },
            { id: "xeno_garde", name: "Xeno-Garde Prime" }
        ],
        bugganes: [ // Mitpal
            { id: "reavers", name: "Primal Reavers" },
            { id: "shamans", name: "Spirit-Bound Shamans" }
        ],
        ethereal: [ // Swathern Lights
            { id: "lumina", name: "Lumina Ascendants" },
            { id: "umbra", name: "Umbra Weavers" }
        ],
        wendigo: [ // Actorian
            { id: "stalkers", name: "Night Stalkers" },
            { id: "corruptors", name: "Soul Corruptors" }
        ]
    };
    function displaySubFactions(mainFactionKey) {
        subFactionButtonsContainer.innerHTML = ''; // Clear previous buttons
        selectedSubFaction = null; // Reset selected sub-faction
        const subs = subFactionsData[mainFactionKey];
        if (subs && subs.length > 0) {
            subs.forEach(sub => {
                const button = document.createElement('button');
                button.type = 'button';
                button.classList.add('sub-faction-button');
                button.dataset.subFaction = sub.id;
                button.textContent = sub.name;
                button.addEventListener('click', () => {
                    document.querySelectorAll('.sub-faction-button').forEach(btn => btn.classList.remove('selected'));
                    button.classList.add('selected');
                    selectedSubFaction = sub.id;
                    console.log('Sub-faction selected:', selectedSubFaction);
                });
                subFactionButtonsContainer.appendChild(button);
            });
            subFactionSelectionContainer.style.display = 'block';
        } else {
            subFactionSelectionContainer.style.display = 'none';
        }
    }
    factionButtons.forEach(button => {
        button.addEventListener('click', () => {
            factionButtons.forEach(btn => btn.classList.remove('selected'));
            button.classList.add('selected');
            selectedFaction = button.dataset.faction;
            console.log('Faction selected:', selectedFaction);
            displaySubFactions(selectedFaction);
        });
    });
    if (creationForm) {
        creationForm.addEventListener('submit', (event) => {
            event.preventDefault(); 
            const characterNameInput = document.getElementById('character-name');
            
            if (!characterNameInput) {
                console.error('Character name input field not found.');
                alert('Error: Character name field is missing. Please refresh.');
                return;
            }
            const characterName = characterNameInput.value.trim();
            if (!characterName) {
                alert('Please enter a character name.');
                characterNameInput.focus();
                return;
            }
            if (!selectedFaction) {
                alert('Please select a faction.');
                return;
            }
            if (subFactionSelectionContainer.style.display !== 'none' && !selectedSubFaction) {
                alert('Please select a sub-faction.');
                return;
            }
            console.log('Character Creation Attempt:');
            console.log('Character Name:', characterName);
            console.log('Selected Faction:', selectedFaction);
            console.log('Selected Sub-Faction:', selectedSubFaction);
            try {
                const username = sessionStorage.getItem('username');
                if (!username) {
                    alert('Error: No active user session found. Please log in again.');
                    window.location.href = 'login.html';
                    return;
                }
                let userCharacters = JSON.parse(localStorage.getItem(`characters_${username}`)) || [];
                if (userCharacters.some(char => char.name.toLowerCase() === characterName.toLowerCase())) {
                    alert('A character with this name already exists for your account. Please choose a different name.');
                    characterNameInput.focus();
                    return;
                }
                const newCharacter = {
                    name: characterName,
                    faction: selectedFaction,
                    subFaction: selectedSubFaction 
                };
                userCharacters.push(newCharacter);
                localStorage.setItem(`characters_${username}`, JSON.stringify(userCharacters));
                console.log(`Character "${characterName}" (Faction: ${selectedFaction}, Sub: ${selectedSubFaction}) saved for user "${username}".`);
                
                sessionStorage.setItem('characterName', characterName);
                sessionStorage.setItem('characterFaction', selectedFaction);
                if (selectedSubFaction) {
                    sessionStorage.setItem('characterSubFaction', selectedSubFaction);
                } else {
                    sessionStorage.removeItem('characterSubFaction'); // Remove if no sub-faction was selected
                }
                console.log('Current character details set in sessionStorage.');
            } catch (e) {
                console.error('Failed to use localStorage/sessionStorage for character details:', e);
                alert('Error saving character data. Please try again or check browser/storage settings.');
                return; 
            }
            
            window.location.href = 'character-select.html';
        });
    } else {
        console.error('Character creation form not found in the DOM.');
    }
});