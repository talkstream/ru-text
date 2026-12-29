#!/usr/bin/env python3
"""gates-record.py — has this folder, exactly as it lies, already passed tools/gates.sh?

    tools/gates-record.py state                     one word for everything the gates read here, and the time
    tools/gates-record.py state --print             the same line by line: compare two to see what has changed
    tools/gates-record.py passed <state>            when the folder passed in this state; nothing, and code 1, if not
    tools/gates-record.py forget                    take the record of this folder back
    tools/gates-record.py write <state> <summary>   leave the record; <summary> is the last line of the selftest

Why it exists. A release pushes one commit three or four times: the branch, main, the tag, the mirror. Every push
ran the same gates over the same bytes, five and a half minutes each. Now a green run leaves a record, and for
seven days gates.sh does not repeat it while nothing has changed.

Why the record is not kept by commit. On 25.12.2026 one commit was green in the folder of the release and red in
the main folder five seconds later: a manifest lay there that git ignored, and check-assets.sh reads every *.json
of the folder. A record kept by commit would have hidden that red line. So the state is of the folder:
  - the tree of HEAD, with no tracked file changed, staged or hidden from git status. The disk does not tell it: a
    file that git ignored, committed by force, lies there as it lay, and only now does check-private.sh read it;
  - the names git sees as untracked. check-listing.sh looks for secrets in those files, and the rule that hides one
    of them may lie outside the folder;
  - every file, folder and link on the disk, tracked or not, ignored or not: name, mode, bytes. Not .git, and not a
    folder under .claude/ that git itself takes for another checkout: no gate goes into it;
  - what git goes by and does not keep in the folder: the attributes, because check-private.sh passes over a file
    that they call binary, and the ignore file of the user, because the copies of the selftest obey it;
  - the programs: what macOS, python3, git and claude say of their versions, the browser build-og.sh would take, and
    for every program the gates call the file it is, with its size and date.

A record is always of the last whole run. gates.sh takes the earlier one back before the first gate, and again
after a run that was not green: red, stopped or killed, it leaves none.

A doubt is a whole run: a file that cannot be read, a link to what was not read here, a program that does not
answer, a record that is old, torn, from the future or of another folder. Nothing is remembered in CI, nor of a run
that skipped a case, nor of one during which a file was written, came or went, even if all was put back. The record
is one file a folder in ~/.cache/ru-text-gates, so nothing piles up; GATES_RECORDS names another place, and
selftest.sh always does.

What it does not see. check-assets.sh follows a path out of the folder: a picture that a stray manifest names there,
or in another checkout under .claude/, may go and the record still stands. GATES_FULL=1 is for that. It does not ask
for the other settings of git, nor for the modules of python3. And during a run it does not see what comes and goes in
assets/og, where build-og.sh itself writes, and outside the folder, where only the two ends of the run are compared.
"""
import contextlib
import glob
import hashlib
import os
import re
import shutil
import stat
import subprocess
import sys
import time

ROOT = os.path.realpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
KEPT = 7 * 24 * 3600
# -VV names the build too: behind one python3 of a version manager there can be two of the same version.
VERSIONS = (["sw_vers"], ["uname", "-srvm"], ["python3", "-VV"], ["git", "--version"], ["claude", "--version"])
# What tools/*.sh call, all but the program that deletes: a shell may put a guard of its own in front of that one, and
# no gate reads what it says.
PROGRAMS = """awk basename cat chmod claude cmp cp cut dash diff dirname env find git grep head ln locale ls mkdir mktemp mv
              perl python3 rsync sed sh sha256sum shasum sort tail touch tr uname uniq unzip wc zip"""


class Doubt(Exception):
    """The state cannot vouch for the folder: the gates have to run."""


def said(*command):
    """What a program prints. One that fails, or does not answer, is a doubt."""
    try:
        r = subprocess.run(command, cwd=ROOT, env=dict(os.environ, GIT_OPTIONAL_LOCKS="0"), capture_output=True, timeout=30, check=True)
    except (OSError, subprocess.SubprocessError) as e:
        raise Doubt(f"no answer from {command[0]}: {e}") from e
    return r.stdout.decode("utf-8", "surrogateescape").rstrip("\n")


def digest(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def the_file(path):
    """Which file a program is. A new build under the old name has another size or date."""
    if not path:
        return "absent"
    info = os.stat(path)
    return f"{os.path.realpath(path)!a}, {info.st_size} bytes, {info.st_mtime_ns}"


def renderer():
    """The browser build-og.sh would take, by its own lines: a second list of candidates here would drift from it."""
    with open(os.path.join(ROOT, "tools/build-og.sh"), encoding="utf-8") as f:
        lines = re.search(r'(?ms)^CHROME=""$.*?^done$', f.read())
    if not lines:
        raise Doubt("tools/build-og.sh no longer chooses its browser where this script looks for it")
    return said("sh", "-c", lines.group() + '\nprintf %s "$CHROME"')


def git_path(name):
    return os.path.join(ROOT, said("git", "rev-parse", "--git-path", name))


def rules_of_git():
    """The files git goes by here and does not keep in the folder, by what they are to it."""
    ignore = said("git", "config", "--type=path", "--default", "", "--get", "core.excludesFile")
    home = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")      # where git looks when the setting is empty
    return {"attributes of this checkout": git_path("info/attributes"),
            "attributes of the user": said("git", "var", "GIT_ATTR_GLOBAL"),
            "attributes of the system": said("git", "var", "GIT_ATTR_SYSTEM"),
            "ignore rules of the user": ignore or os.path.join(home, "git/ignore")}


def another_checkout(path):
    """Does git itself take the folder for one? A .git that leads nowhere does not make it so: git goes in, and the gates with it."""
    if not os.path.lexists(os.path.join(path, ".git")):
        return False
    try:
        return os.path.realpath(said("git", "-C", path, "rev-parse", "--show-toplevel")) == path
    except Doubt:
        return False


def on_disk(folder=ROOT):
    """(path, line, date) for everything in the folder. The date is of the last writing; of a folder, of the last coming or going in it."""
    for name in sorted(os.listdir(folder)):
        path = os.path.join(folder, name)
        rel = os.path.relpath(path, ROOT)
        if rel == ".git" or (rel.startswith(".claude" + os.sep) and another_checkout(path)):
            continue
        info = os.lstat(path)
        mode = f"{stat.S_IMODE(info.st_mode):o}"
        if stat.S_ISDIR(info.st_mode):
            yield path, f"folder {rel!a} {mode}", 0 if rel == os.path.join("assets", "og") else info.st_ctime_ns
            yield from on_disk(path)
        elif stat.S_ISREG(info.st_mode):
            yield path, f"file {rel!a} {mode} {digest(path)}", info.st_ctime_ns
        elif stat.S_ISLNK(info.st_mode):
            yield path, f"link {rel!a} to {os.readlink(path)!a}", info.st_ctime_ns
        else:
            raise Doubt(f"{rel} is neither a file, nor a folder, nor a link")


def state():
    """(the lines that make the state, [(name, date)] of what lies in the folder)."""
    if os.environ.get("CI"):
        raise Doubt("this is CI, and nothing is remembered here")
    lines = ["tree " + said("git", "rev-parse", "--verify", "HEAD^{tree}")]
    if said("git", "status", "--porcelain", "--untracked-files=no"):
        raise Doubt("a tracked file is changed or staged")
    if re.search(r"(?m)^[^H] ", said("git", "ls-files", "-v")):
        raise Doubt("a tracked file is hidden from git status")
    lines += ["untracked " + ascii(name) for name in said("git", "ls-files", "--others", "--exclude-standard", "-z").split("\0") if name]
    disk = list(on_disk())
    read = {path for path, _, _ in disk}
    for path, line, _ in disk:
        if os.path.islink(path) and os.path.realpath(path) not in read:
            raise Doubt(line + ": that was not read here")
    lines += [line for _, line, _ in disk]
    lines += [f"the {what} are {digest(path) if os.path.exists(path) else 'absent'}" for what, path in rules_of_git().items()]
    for command in VERSIONS:
        lines.append(f"{command[0]} says " + (ascii(said(*command)) if shutil.which(command[0]) else "nothing, it is absent"))
    lines.append("build-og renders with " + the_file(renderer()))
    lines += [f"{name} is {the_file(shutil.which(name))}" for name in PROGRAMS.split()]
    return lines, [(os.path.relpath(path, ROOT), date) for path, _, date in disk]


def word(lines):
    return hashlib.sha256("\n".join(lines).encode("ascii")).hexdigest()


def unmoved(what, since):
    """A doubt if anything here was written, came or went since then, even if all of it is back as it was."""
    lines, dates = state()
    if word(lines) != what:
        raise Doubt("the folder is not what it was when the run began")
    dates.append(("the top folder", os.stat(ROOT).st_ctime_ns))
    rules = git_path("info")           # the attributes and the ignore rules of this checkout
    for path in (git_path("index"), git_path("logs/HEAD"), rules, *glob.glob(os.path.join(rules, "*"))):
        if os.path.exists(path):
            dates.append((f"git's {os.path.basename(path)}", os.stat(path).st_ctime_ns))
    for name, date in dates:
        if date >= since:
            raise Doubt(f"{name} was written, or something came or went in it, while the gates ran")


def record():
    """One file a folder, named after it: two folders with the same files do not answer for each other."""
    place = os.environ.get("GATES_RECORDS") or os.path.expanduser("~/.cache/ru-text-gates")
    return os.path.join(place, hashlib.sha256(os.fsencode(ROOT)).hexdigest()[:16])


def content(what, when):
    return f"{what} passed at {when}: {ROOT!a}\n"


def passed(what):
    """When the folder passed in this state, or None. A record is believed only if it is, byte for byte, one that write() leaves."""
    try:
        with open(record(), "rb") as f:
            text = f.read().decode("ascii", "replace")
    except OSError:
        return None
    when = re.search(r" passed at (\d{1,11}): ", text)
    if not when or text != content(what, int(when[1])) or not 0 <= time.time() - int(when[1]) < KEPT:
        return None
    return int(when[1])


def write(what, since, summary):
    if not re.fullmatch(r"selftest: \d+ passed, 0 failed", summary):
        raise Doubt(f"the selftest says «{summary}»: only a run with every case passed is remembered")
    unmoved(what, since)
    path = record()
    new = f"{path}.{os.getpid()}"      # a name of its own: another run of this folder may be writing at this moment
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(new, "w", encoding="ascii") as f:
        f.write(content(what, int(time.time())))
    os.replace(new, path)


def main(args):
    now = time.time_ns()
    what, _, then = args[1].partition(".") if len(args) > 1 else ("", "", "")
    if args == ["state"]:
        print(f"{word(state()[0])}.{now}")
    elif args == ["state", "--print"]:
        print("\n".join(state()[0]))
    elif len(args) == 2 and args[0] == "passed":
        when = passed(what)
        if when is None:
            return 1
        print(time.strftime("%d.%m.%Y %H:%M", time.localtime(when)))
    elif args == ["forget"]:
        with contextlib.suppress(FileNotFoundError, NotADirectoryError):
            os.unlink(record())
    elif len(args) == 3 and args[0] == "write":
        write(what, int(then), args[2])
    else:
        print(__doc__.split("\n\n")[1], file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1:]))
    except (Doubt, OSError, ValueError) as e:
        print(f"gates-record: {'the record was not taken back' if sys.argv[1:] == ['forget'] else 'no record for this run'}: {e}", file=sys.stderr)
        sys.exit(1)
