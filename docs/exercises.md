# Exercises

Reading explains a pipeline, and breaking one makes you understand it. Nothing here can do
harm: `./project.sh clean` and `start` give you a new one.

They go from easy to hard. Each says where to look if you are stuck.

## Getting to know it

1. **Follow a run.** Make [your first change](first-change.md), then open its run on the
   forge and unfold every step. Which one takes the longest?
2. **Hit the cache.** Start the workflow `ci` again by hand, at *Actions → ci → Run
   workflow*. Find `Cache restored` and `Skipping` in the log of a build. Now change one
   character in a script, and find `Cache not found`. *(See
   [the cache](how-it-works.md#the-cache-and-why-it-has-no-restore-keys).)*
3. **Be refused.** Try to commit `fixed stuff`. Then go round the hook with `--no-verify`,
   open a pull request, and see who catches you now.

## Building on it

4. **Add a format** to the CI, with a test for it. *(See the
   [recipe](recipes.md#add-a-format-to-the-ci).)*
5. **Write a test that fails.** Make an empty page, a black scene or a silent piece, and
   check that the tests notice. If they don't, improve them.
6. **Protect `main`**, and try to get round it. *(See the
   [recipe](recipes.md#protect-main).)*
7. **Show the pull request.** Let the job `deploy` put the files of a pull request in
   `/site/preview/<number>/`, so that a reviewer can look at them. When should they be
   deleted, and by which event?
8. **Number by itself.** Write a workflow that reads the commits since the last tag and
   sets the next one: `feat` raises the second number, `fix` the third.

## Breaking it

9. **Run out of memory.** In `blender-dev`, set `JOB_MEMORY=200m` in `.env`, run
   `./project.sh start`, and start the workflow `full`. Find the one word in the log that
   tells the reason. Would you have seen it?
10. **Lose the runner.** Start a long run, and stop the container with `docker compose stop
    runner`. What does the forge say, after how long, and what happens when the runner is
    back?
11. **Deploy from a branch.** Change `if:` of the job `deploy` on a branch, and push it. It
    works. Why is that a problem, and who could prevent it? *(See [what is not
    protected](security.md#what-is-not-protected).)*
12. **Remember too much.** Add `restore-keys: build-` to the cache, change the colour of
    something, and look at the website. Explain what you see.

## Games

These are for `heaps-dev` and `godot-dev`; [games](games.md) has the background.

13. **Break it where no compiler looks.** In `godot-dev`, add `get_node("Basket").show()` to
    `_ready` in `main.gd`. The export works. Which check finds it? Then comment out the first
    of the two starts in `linux()` of `ci/play.py`, and try again.
14. **Make Windows different.** Draw something only there: `OS.get_name() == "Windows"` in
    Godot, `Sys.systemName() == "Windows"` in Haxe. How small can it be before
    `ci/play.py windows` accepts it?
15. **Play in the CI.** Add `xdotool` to the toolbox, and let `ci/play.py` press Space and
    hold an arrow key. Did the basket move? Chance is in the way: find out how to take it
    away for a test.
16. **Save space.** The Godot build for macOS is 150 MB, as the `.dmg` isn't compressed. Build
    a `.zip` instead, and change what else depends on it. What does the player lose?

## Changing the ground

17. **Isolate the jobs** with [Docker in
    Docker](security.md#more-isolation-docker-in-docker), and run the probe again.
18. **Lose everything.** Make a [backup](recipes.md#back-up-and-restore), run `clean`, and
    get it back. How long did it take?
19. **Add a second runner** on another computer, for jobs with a graphics card. What has to
    change so that it reaches the forge, and how does a job find it? *(Tip: labels.)*
20. **Move.** Take the project to [Woodpecker](alternatives.md#ci) or GitHub. Count the
    lines you had to change, and the ones you didn't.
