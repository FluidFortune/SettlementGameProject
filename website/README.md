# Settlement — design journal

Static, responsive concept website. No dependencies, backend, build step, or external media requests. The working title and illustrations are editorial choices; all SVGs are local schematic concept art, not the image previews in the original conversation.

## Publish to GitHub Pages
1. Extract the ZIP into a repository root (index.html, style.css, script.js, art/ and .nojekyll should be at the root).
2. Commit and push to the repository's main branch.
3. In GitHub repository Settings → Pages, choose Deploy from a branch, main, / (root), and Save.
4. Open the URL shown in Pages settings. Relative asset paths work in project sites.

For local preview: `python3 -m http.server 8000` from this directory, then open http://localhost:8000. You can also open index.html directly. The prototype checklist uses browser local storage; it is not synchronized across devices. This is a design website, not a playable Godot game.
