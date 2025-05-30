document.addEventListener('DOMContentLoaded', () => {
    const loginForm = document.getElementById('login-form');

    if (loginForm) {
        loginForm.addEventListener('submit', (event) => {
            event.preventDefault(); // Prevent actual form submission

            const usernameInput = document.getElementById('username');
            const passwordInput = document.getElementById('password');

            if (usernameInput && passwordInput) {
                const username = usernameInput.value;
                const password = passwordInput.value;

                console.log('Login Attempt Details:');
                console.log('Username:', username);
                // Avoid logging passwords in production, even to console.
                // For this demo, it's fine, but good practice to note.
                console.log('Password: [HIDDEN FOR DEMO]'); 

                // Placeholder for actual authentication logic.
                // For now, we'll assume any input is valid.

                // Store a simple 'logged-in' status in sessionStorage.
                // In a real app, this would be a more secure token.
                try {
                    sessionStorage.setItem('isLoggedIn', 'true');
                    sessionStorage.setItem('username', username);
                    console.log('User marked as logged in (sessionStorage).');
                } catch (e) {
                    console.error('Failed to use sessionStorage:', e);
                    // Fallback or error message if sessionStorage is unavailable
                }
                
                // Redirect to the character selection page
                console.log('Redirecting to character selection page.');
                window.location.href = 'character-select.html';
            } else {
                console.error('Username or password input field not found.');
                alert('Error: Login form fields are missing. Please contact support.');
            }
        });
    } else {
        console.error('Login form (#login-form) not found in the DOM.');
        // Potentially show a user-facing error if the form itself is missing.
    }
});