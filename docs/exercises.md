# Exercises

Reading explains a pipeline, and breaking one makes you understand it. Nothing here can do
harm: `./project.sh clean` and `start` give you a new one.

They go from easy to hard. Each says where to look if you are stuck.

## Getting to know it

1. **Follow a run.** Make [your first change](first-change.md), then open its run on the
   forge and unfold every step. Which one takes the longest?
2. **Hit the cache.** Start the workflow `ci` again by hand, at *Actions → ci → Run
   workflow*. Find `Restored build from the cache` and `Skipping` in the log of a build. Now
   change one character in a script, and find `No cache … yet`. *(See
   [the cache](how-it-works.md#the-cache-and-why-it-takes-no-older-key).)*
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
12. **Remember too much.** Take the hash out of the key of the cache, change the colour of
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

## Websites

These are for `lamp-dev` and the others with a database; [websites](websites.md) has the background.

17. **Break only production.** Follow [the example](websites.md#now-one-that-goes-wrong), and watch the
    website while it is deployed: `while sleep 0.5; do curl -s -o /dev/null -w '%{http_code} ' http://lamp-dev.localhost:8088; done`.
    How long is it away? What takes the time?
18. **Steal the password.** Write a workflow that looks for the database: `getent hosts database`, `env`,
    the volume `lamp-dev_data`. Then get it another way, as [security](security.md#what-is-not-protected)
    hints. What would stop you?
19. **Rename a column without harm.** Rename `message` to `text` so that `./site.sh rollback` works
    after every step. How many releases do you need?
20. **Compare.** Add the same field in two of the six. Which one made you write less, and which one
    told you more when you made a mistake?

## Changing the ground

21. **Isolate the jobs** with [Docker in
    Docker](security.md#more-isolation-docker-in-docker), and run the probe again.
22. **Lose everything.** Make a [backup](recipes.md#back-up-and-restore), run `clean`, and
    get it back. How long did it take?
23. **Add a second runner** on another computer, for jobs with a graphics card. What has to
    change so that it reaches the forge, and how does a job find it? *(Tip: labels.)*
24. **Move.** Take the project to [Woodpecker](alternatives.md#ci) or GitHub. Count the
    lines you had to change, and the ones you didn't.
