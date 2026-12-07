//! Icônes vectorielles SVG 16x16 centrées et distinctes par application dans la barre d'onglets.

use gtk4::gio::{self, prelude::*};
use gtk4::glib;

/// Identifie la clé d'application à partir du nom de processus (`comm`) et de la ligne de commande (`cmdline`).
pub fn detecter_app(comm: &str, cmdline: &str) -> String {
    let c = comm.trim().to_ascii_lowercase();
    let cl = cmdline.to_ascii_lowercase();

    // Détection prioritaire via cmdline pour les CLI lancées via node / python / env
    for (motif, cle) in [
        ("claude", "claude"),
        ("antigravity", "agy"),
        ("agy", "agy"),
        ("gemini", "agy"),
        ("codex", "codex"),
        ("lazygit", "git"),
        ("pnpm", "pnpm"),
        ("npm", "npm"),
        ("bun", "node"),
        ("vite", "node"),
        ("pytest", "python"),
        ("nvim", "nvim"),
        ("btop", "htop"),
        ("htop", "htop"),
        ("yazi", "yazi"),
        ("docker", "docker"),
        ("podman", "docker"),
    ] {
        if c == motif || cl_contient_mot(&cl, motif) {
            return cle.to_string();
        }
    }

    match c.as_str() {
        "vim" | "vi" | "nano" | "hx" | "helix" => "nvim".into(),
        "git" => "git".into(),
        "cargo" | "rustc" | "rustup" => "cargo".into(),
        "node" | "nodejs" | "deno" => "node".into(),
        "python" | "python3" | "uv" | "pip" | "pip3" => "python".into(),
        "ssh" | "mosh" | "scp" | "sftp" => "ssh".into(),
        "top" => "htop".into(),
        "ranger" | "lf" => "yazi".into(),
        "man" | "less" => "man".into(),
        "" | "bash" | "zsh" | "fish" | "sh" | "dash" | "nu" => "shell".into(),
        autre => autre.to_string(),
    }
}

fn cl_contient_mot(cmdline: &str, mot: &str) -> bool {
    cmdline.split(|ch: char| ch == '\0' || ch == '/' || ch == ' ' || ch == '\t').any(|tok| {
        tok == mot
            || tok.strip_suffix(".js") == Some(mot)
            || tok.strip_suffix(".mjs") == Some(mot)
            || tok.strip_suffix(".py") == Some(mot)
    })
}

/// Retourne une icône vectorielle 16x16 parfaitement centrée (SVG intégré) pour la clé détectée.
pub fn icone_pour_app(app_key: &str, accent_hex: &str) -> gio::Icon {
    let svg = match app_key {
        // Claude : étoile solaire corail
        "claude" => r##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="16" height="16">
  <g stroke="#d97757" stroke-width="1.6" stroke-linecap="round">
    <line x1="8" y1="2.2" x2="8" y2="13.8"/>
    <line x1="2.2" y1="8" x2="13.8" y2="8"/>
    <line x1="3.9" y1="3.9" x2="12.1" y2="12.1"/>
    <line x1="12.1" y1="3.9" x2="3.9" y2="12.1"/>
  </g>
  <circle cx="8" cy="8" r="2.1" fill="#d97757"/>
</svg>"##.to_string(),

        // Agy / Gemini / Antigravity : étoile 4 branches lumineuse bleu-violet
        "agy" => r##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="16" height="16">
  <path fill="#7aa2f7" d="M8 1.5 C8.5 5.4 10.6 7.5 14.5 8 C10.6 8.5 8.5 10.6 8 14.5 C7.5 10.6 5.4 8.5 1.5 8 C5.4 7.5 7.5 5.4 8 1.5 Z"/>
  <circle cx="8" cy="8" r="1.4" fill="#c0caf5"/>
</svg>"##.to_string(),

        // Codex / OpenAI : hexagone émeraude
        "codex" => r##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="16" height="16">
  <polygon points="8,1.8 13.4,4.9 13.4,11.1 8,14.2 2.6,11.1 2.6,4.9" fill="none" stroke="#10a37f" stroke-width="1.7" stroke-linejoin="round"/>
  <circle cx="8" cy="8" r="2.2" fill="#10a37f"/>
</svg>"##.to_string(),

        // Neovim / Vim : N vert
        "nvim" => r##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="16" height="16">
  <path fill="none" stroke="#57a143" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" d="M3.5 13V3l9 10V3"/>
</svg>"##.to_string(),

        // Git / Lazygit : branche orange
        "git" => r##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="16" height="16">
  <g fill="none" stroke="#f05032" stroke-width="1.6" stroke-linecap="round">
    <line x1="4.5" y1="4.5" x2="4.5" y2="11.5"/>
    <path d="M11.5 5.5 C11.5 8.5 4.5 7.5 4.5 10.5"/>
  </g>
  <circle cx="4.5" cy="3.5" r="1.8" fill="#f05032"/>
  <circle cx="4.5" cy="12.5" r="1.8" fill="#f05032"/>
  <circle cx="11.5" cy="4.5" r="1.8" fill="#f05032"/>
</svg>"##.to_string(),

        // Rust / Cargo : engrenage cuivré
        "cargo" => r##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="16" height="16">
  <circle cx="8" cy="8" r="4.2" fill="none" stroke="#dea584" stroke-width="2.2"/>
  <g stroke="#dea584" stroke-width="2" stroke-linecap="round">
    <line x1="8" y1="1.6" x2="8" y2="3.4"/>
    <line x1="8" y1="12.6" x2="8" y2="14.4"/>
    <line x1="1.6" y1="8" x2="3.4" y2="8"/>
    <line x1="12.6" y1="8" x2="14.4" y2="8"/>
  </g>
</svg>"##.to_string(),

        // pnpm : grille jaune-orange
        "pnpm" => r##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="16" height="16">
  <rect x="2" y="2" width="3.5" height="3.5" rx="0.7" fill="#f69220"/>
  <rect x="6.25" y="2" width="3.5" height="3.5" rx="0.7" fill="#f69220"/>
  <rect x="10.5" y="2" width="3.5" height="3.5" rx="0.7" fill="#f69220"/>
  <rect x="10.5" y="6.25" width="3.5" height="3.5" rx="0.7" fill="#f69220"/>
  <rect x="6.25" y="6.25" width="3.5" height="3.5" rx="0.7" fill="#9ea7ad"/>
  <rect x="2" y="10.5" width="3.5" height="3.5" rx="0.7" fill="#9ea7ad"/>
  <rect x="6.25" y="10.5" width="3.5" height="3.5" rx="0.7" fill="#9ea7ad"/>
  <rect x="10.5" y="10.5" width="3.5" height="3.5" rx="0.7" fill="#9ea7ad"/>
</svg>"##.to_string(),

        // Node / npm : hexagone vert
        "node" | "npm" => r##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="16" height="16">
  <polygon points="8,1.8 13.4,4.9 13.4,11.1 8,14.2 2.6,11.1 2.6,4.9" fill="#68a063"/>
  <circle cx="8" cy="8" r="2.1" fill="#1b211e"/>
</svg>"##.to_string(),

        // Python : double pilule bleu + jaune
        "python" => r##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="16" height="16">
  <rect x="3" y="2.2" width="7.5" height="5.4" rx="2.2" fill="#3776ab"/>
  <rect x="5.5" y="8.4" width="7.5" height="5.4" rx="2.2" fill="#ffd43b"/>
  <circle cx="5.2" cy="4.3" r="0.9" fill="#ffffff"/>
  <circle cx="10.8" cy="11.7" r="0.9" fill="#1b211e"/>
</svg>"##.to_string(),

        // Docker / Podman : conteneur bleu
        "docker" => r##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="16" height="16">
  <rect x="2.2" y="7.5" width="11.6" height="5.5" rx="1.6" fill="#2496ed"/>
  <rect x="3.5" y="4.2" width="2.4" height="2.4" rx="0.5" fill="#2496ed"/>
  <rect x="6.8" y="4.2" width="2.4" height="2.4" rx="0.5" fill="#2496ed"/>
  <rect x="10.1" y="4.2" width="2.4" height="2.4" rx="0.5" fill="#2496ed"/>
</svg>"##.to_string(),

        // SSH : serveur cyan
        "ssh" => r##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="16" height="16">
  <rect x="2" y="2.6" width="12" height="4.4" rx="1.2" fill="none" stroke="#56b6c2" stroke-width="1.5"/>
  <rect x="2" y="9" width="12" height="4.4" rx="1.2" fill="none" stroke="#56b6c2" stroke-width="1.5"/>
  <circle cx="4.5" cy="4.8" r="0.9" fill="#56b6c2"/>
  <circle cx="4.5" cy="11.2" r="0.9" fill="#56b6c2"/>
</svg>"##.to_string(),

        // htop / btop : courbe activité rose
        "htop" => r##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="16" height="16">
  <polyline points="1.8,9 4.6,9 6.5,3.5 9.3,12.5 11.2,7 14.2,7" fill="none" stroke="#e06c75" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>
</svg>"##.to_string(),

        // yazi / gestionnaire fichiers : dossier doré
        "yazi" => r##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="16" height="16">
  <path fill="#e5c07b" d="M2 4.2 C2 3.3 2.7 2.6 3.6 2.6 H6.5 L8 4.2 H12.4 C13.3 4.2 14 4.9 14 5.8 V11.8 C14 12.7 13.3 13.4 12.4 13.4 H3.6 C2.7 13.4 2 12.7 2 11.8 Z"/>
</svg>"##.to_string(),

        // Shell au repos ou autre commande : icône terminal >_ centrée dans la couleur d'accent
        _ => format!(
            r##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="16" height="16">
  <rect x="1.6" y="2.6" width="12.8" height="10.8" rx="2.4" fill="none" stroke="{accent_hex}" stroke-width="1.4"/>
  <path d="M4.4 6.1 L7.1 8 L4.4 9.9" fill="none" stroke="{accent_hex}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>
  <line x1="8.3" y1="9.9" x2="11.6" y2="9.9" stroke="{accent_hex}" stroke-width="1.5" stroke-linecap="round"/>
</svg>"##
        ),
    };

    let bytes = glib::Bytes::from_owned(svg.into_bytes());
    gio::BytesIcon::new(&bytes).upcast::<gio::Icon>()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_detection_apps() {
        assert_eq!(detecter_app("claude", "claude\0--resume"), "claude");
        assert_eq!(detecter_app("node", "node\0/usr/bin/claude"), "claude");
        assert_eq!(detecter_app("agy", "agy"), "agy");
        assert_eq!(detecter_app("node", "node\0/home/u/.npm-global/bin/codex"), "codex");
        assert_eq!(detecter_app("node", "node\0/usr/bin/pnpm\0dev"), "pnpm");
        assert_eq!(detecter_app("bash", "/bin/bash"), "shell");
    }
}
