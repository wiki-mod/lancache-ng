s=open('cand.sh',newline='').read()
def r(a,b=''):
    global s
    assert s.count(a)==1,(s.count(a),a); s=s.replace(a,b)
mv=[]
def z(a):  # Block unverändert in den Kopf
    r(a+'\n'); mv.append(a)
z('''# What: 1 once the root table named the command
# Why: only such a command may install a missing tool
# From: Issue #1683
COMMAND_CHANGES_HOST=0
''')
z('''# What: the exit frame: its shell, handler, end flag, files
# Why: after a signal $? may be 0; the flag proves the end
# From: Issue #1683 | PR #2017
EXIT_FRAME_PID=""
EXIT_HANDLER=""
EXIT_COMPLETE=0
WORK_PATHS=()
''')
z('''# What: names stack_compose removes from compose's env
# Why: compose takes them from the env files, not the shell
# From: Issue #1683 | PR #2020
readonly -a STACK_COMPOSE_UNSET_NAMES=(LANCACHE_IMAGE_REGISTRY LANCACHE_IMAGE_PREFIX LANCACHE_IMAGE_CHANNEL
    LANCACHE_IMAGE_TAG)
''')
z('''# What: the exit frame that paused convergence; empty: none
# Why: a backup inside an update leaves its pause alone
# From: Issue #1683 | PR #2017
CONVERGENCE_PAUSED_BY=""
CONVERGENCE_HINT=""
ROLLBACK_RUNS=0
''')
z('''# What: replaced settings: file, its copy, override copy
# Why: install and secondary go back the same way
# From: Issue #1683 | PR #2017
SETTINGS_FILE="" SETTINGS_COPY="" SETTINGS_OVERRIDE_COPY=""
SETTINGS_COMPLETE=1
# What: files the run added next to them
# Why: they go with the new settings
# From: Issue #1683 | PR #2017
SETTINGS_ADDED=()
''')
z('''# What: the commit prepare_code_move has tried
# Why: a push during the backup must not slip in untested
# From: Issue #1683 | PR #2017
_UPDATE_TESTED_COMMIT=""
''')
r('''# What: one host-wide lock for runs that change the stack
# Why: two runs at once stop, write and start each other
# From: Issue #1683
readonly OPERATION_LOCK_DIR=/run/lancache-ng
readonly OPERATION_LOCK_FILE="${OPERATION_LOCK_DIR}/operation.lock"

''')
r('''OPERATION_LOCK_HOLDER=""
try_operation_lock() {''','''try_operation_lock() {''')
r('''readonly OPERATION_LOCK_STARTS="; starts the stack unit"
let_units_start''','let_units_start')
r('''SECONDARY_SETTINGS_NAME=secondary
secondary_settings_dir''','secondary_settings_dir')
r('''readonly STACK_STOPPED_BY_DOCKER=/run/lancache-ng/stopped-by-docker
''','''readonly STACK_STOPPED_BY_DOCKER="${OPERATION_LOCK_DIR}/stopped-by-docker"
''')
r('''# What: mark of OpenRC: the stack stopped along with Docker
''','''# What: one host-wide lock for runs that change the stack
# Why: two runs at once stop, write and start each other
# From: Issue #1683
readonly OPERATION_LOCK_DIR=/run/lancache-ng
readonly OPERATION_LOCK_FILE="${OPERATION_LOCK_DIR}/operation.lock"
readonly OPERATION_LOCK_STARTS="; starts the stack unit"
OPERATION_LOCK_HOLDER=""
# What: mark of OpenRC: the stack stopped along with Docker
''')
extra='''# What: folder of a secondary's settings in the state root
# Why: a channel switch then swaps code, never settings
# From: Issue #1683 | PR #2017
SECONDARY_SETTINGS_NAME=secondary
# What: results of the last env file read; [i] is one line
# Why: subshells per key would make an update slow
# From: Issue #1683
_ENV_P_KEY=() _ENV_P_RAW=() _ENV_P_VALUE=() _ENV_P_FIRST=() _ENV_P_LAST=() _ENV_P_SET=()
_ENV_P_ERROR="" _ENV_P_LOOKUP="" _ENV_P_PROC="" _ENV_P_VALUE_OUT=""
declare -A _ENV_P_MAP=()
# What: the lines of one key, and the one that counts
# Why: the last line wins, as in compose
# From: Issue #1683
_ENV_S_RAW=() _ENV_S_VALUE=() _ENV_S_PICK=-1
# What: env file under watch and its changed keys
# Why: a failed migration puts back only what it changed
# From: Issue #1683
_ENV_CHANGED_IN=""
declare -A _ENV_CHANGED_KEYS=()
# What: first commit no remote holds; empty: none
# Why: such work must not be lost by a move or a cleanup
# From: Issue #1683
UNPUSHED_COMMIT=""
'''
r('''APK_DOCKER_PACKAGES=(docker "${APK_COMPOSE}" "${APK_BUILDX}")
''','''APK_DOCKER_PACKAGES=(docker "${APK_COMPOSE}" "${APK_BUILDX}")
'''+''.join(mv)+extra)
open('n14.sh','w',newline='').write(s)
