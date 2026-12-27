import re
p='evidence/raw/p09-pr/pr-text.md'; s=open(p,encoding='utf-8',newline='').read()
def r(a,b):
    global s; assert s.count(a)==1,(s.count(a),a[:60]); s=s.replace(a,b)
r('grows by 2,607 lines (23 %)','grows by 2,603 lines (23 %)')
r('| 11,438 | 14,045 | +2,607 |','| 11,438 | 14,041 | +2,603 |'); r('| 7,741 | 9,452 | +1,711 |','| 7,741 | 9,437 | +1,696 |')
r('| 2,834 | 3,642 | +808 |','| 2,834 | 3,651 | +817 |'); r('| 863 | 951 | +88 |','| 863 | 953 | +90 |'); r('| 427 | 571 | +144 |','| 427 | 573 | +146 |'); r('| all others | +528 |','| all others | +524 |')
a=s.index('- **AG-CODE-011: 20 of the 64 commits'); b=s.index('- AG-CODE-012: length and structure')
s=s[:a]+'''- **AG-CODE-011: 20 of the 72 commits had no valid proof when they were written.** By decision of the maintainer of 2026-12-27 (word for word in e9e49325) the code stays, and reasoning, search, merge and second search were made up afterwards, in setup.sh only. Nobody searched properly before those commits, and this does not claim it. The reasoning for 46 capabilities was written down first; two of them were added after both finds had already been seen while reading. The search found six more duplicates and one fault, fixed in 41bcba8c, ae707412, d29d8cf9, 9fe727c8, 3735d8a7, d191e281 and b8a2b06b.

  | commits | capabilities searched again in setup.sh |
  |---|---|
  | 1389b5ff | way back of single `.env` keys |
  | f99279c6, b3951a95 | taking over old values; storing only what differs from the default |
  | b558a5c4 | yes/no values, zones, PXE values, output format, strict networks |
  | b987e0ad | end of a run, temp files, lock, convergence, way back, addresses, role and place of a stack, settings files, host services, images, containers, waiting, questions, downloads, daily runs, archives, snapshots, packages, volumes, paths, SOT lists, channel link, 0.3 migration, old secondary, run state |
  | 62ac88fe | image tag and channel word |
  | 53d336dd | blanks around a text |
  | 00439926, de0e692f | restore on a host without an install; waiting for a state |
  | 920f7ace, 83d2558e, cd0f94c6, 8986ea71, 41181ceb, 42dfce31 | none: only comments or one message |
  | 6e615ca6, 2fd209ed | none: no file changed |
  | aea54f6d, d7ef4700, edaded23 | **still without proof**: outside setup.sh |

  Correction: 41bcba8c names the wrong search for its find; e9e49325 says which one it was.
'''+s[b:]
r('the five commits after it add three functions, each with a caller.','the commits after it add five functions, each with a caller.')
r('The CI of this pull request is green at de0e692f (run 52121903265).','The CI of this pull request is green at e9e49325 (run 52126784193).')
r('run again at 148d5d7c; the commit after it changes only one message and one comment','run at 148d5d7c, not again after it')
r('20 runs, also at 148d5d7c:','20 runs, also at e9e49325, with the same result as at 148d5d7c:')
r('- update of a real 0.3.2 install with its original images','''- again at e9e49325 on a bare Debian 13, setup.sh only from `curl | bash`: primary with HTTPS, install again with "no" and with "yes" to the overwrite question, `update`, secondary; an external DNS server that does not answer is undone, and after a TERM in the middle of that way back the convergence timer stays off and the message names the command to go on
- update of a real 0.3.2 install with its original images''')
r('- After the Docker restart of a 0.3 migration the health baseline','- When the way back of the external DNS setting, or of a cut off 0.3 migration, fails or is stopped, the convergence timer stays off. Before, it started again on a half restored stack.\n- After the Docker restart of a 0.3 migration the health baseline')
i=s.index(' .github/scripts/ci.sh  '); j=s.index('```',i); s=s[:i]+open('.arbeit/stat').read()+s[j:]
open(p,'w',encoding='utf-8',newline='').write(s)
