eval "$(sed -n '/^git_ref_exists() {/,/^}/p' /w/n8.sh)"; die(){ echo "DIE $*"; exit 1; }
cd /tmp; git init -q r; git -C r -c user.name=a -c user.email=a@b commit -q --allow-empty -m x
(git_ref_exists r HEAD; echo "HEAD $?"); (git_ref_exists r refs/stash; echo "stash $?"); (git_ref_exists fehlt refs/stash; echo "nie $?"); echo "rc $?"
mkdir -p '/tmp/a b'; cp /w/n8.sh '/tmp/a b/setup.sh'; cd '/tmp/a b'; for x in setup.sh ./setup.sh '/tmp/a b/setup.sh'; do bash "$x" --help | head -2; done; ln -s '/tmp/a b/setup.sh' /tmp/l; bash /tmp/l --help | head -1; cat setup.sh | bash -s -- --help | head -1
