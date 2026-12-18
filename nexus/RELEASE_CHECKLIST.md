# Nexus release checklist

Upload page: https://www.nexusmods.com/monsterhunterrise/mods/add

1. Bump `VERSION` in `reframework/autorun/ProofOfAHeroWhenWeak.lua` and add a `CHANGELOG.md` entry.
2. Run `.\scripts\package.ps1` to build `dist\ProofOfAHeroWhenWeak-<version>.zip`.
3. Test the zip: install it with Fluffy Mod Manager or Vortex on a clean setup, then start a quest and open the REFramework menu.
4. Commit, tag (`git tag v<version>`), and push with tags. Then attach the zip to a GitHub release:
   `gh release create v<version> dist\ProofOfAHeroWhenWeak-<version>.zip --notes-file <notes>`
5. Fill in the Nexus page:
   - **Name:** Proof of a Hero When Weak
   - **Category:** Audio (or Music, depending on what the category list shows)
   - **Summary:** paste `nexus/summary.txt`
   - **Description:** paste `nexus/description.bbcode`
   - **Requirements:** REFramework (mod 26)
   - **Permissions:** pick the options that match the MIT license (others may modify and reupload with credit)
   - **Files:** upload the zip as the Main file, with version = `VERSION`
   - **Images:** at least one screenshot. A shot of the REFramework menu panel showing a weak monster works well.
   - **Video (optional):** a clip of the switch happening. This sells an audio mod better than any screenshot.
6. After publishing, put the Nexus link in `README.md`.
