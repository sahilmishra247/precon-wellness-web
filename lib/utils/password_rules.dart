/// Matches the backend's rule for new passwords. Signing in doesn't check it,
/// because older accounts may have shorter ones.
const int minPasswordLength = 8;

/// What is wrong with a new password, or null when it's fine.
String? newPasswordProblem(String password) =>
    password.length < minPasswordLength ? 'Use at least $minPasswordLength characters' : null;
