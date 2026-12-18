# Nexus release checklist

Upload page: https://www.nexusmods.com/monsterhunterrise/mods/add

1. On a branch, bump `VERSION` in `reframework/autorun/ProofOfAHeroWhenWeak.lua` and add a `## <version>` entry to `CHANGELOG.md`.
2. Push the branch. CI publishes a `dev-<branch>` pre-release: download its zip and test it in game (Fluffy, Vortex or manual install).
3. Open a pull request into `main` and merge it. CI publishes the GitHub release `v<version>` with the zip attached.
4. Download that zip from the GitHub release. This is the file you upload to Nexus.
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
