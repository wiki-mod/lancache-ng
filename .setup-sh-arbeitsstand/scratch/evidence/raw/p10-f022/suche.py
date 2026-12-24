# Aufruf im Worktree: python3 -I suche.py ; Ausgabe je Punkt: Funktionen in setup.sh, andere Dateien, Zahl am Stand 65a77979
import re,subprocess
P=[('J-05/J-06','Vorgaben gehoeren nicht als Kopie in die .env',r'env_or_sot_default|same as (the )?default|drop.*default|default_env|append_env_line|_env_keys_set_locked|set_env_key'),
('J-09','Plattform vor Aenderung pruefen',r'uname -m|dpkg --print-architecture|aarch64|x86_64|linux/(amd64|arm64)|build_matrix|platform_supported'),
('J-10','Kanal gegen Tag: Widerspruch melden',r'require_one_code_choice|LANCACHE_SETUP_GIT_REF|contradict|disagree|lancache_tag_kind'),
('J-16','eine IPv4-Regel',r'is_valid_ipv4|\[0-9\]\{1,3\}|\\\.\[0-9\]|25\[0-5\]|octet|ipv4_in_cidr|inet_aton|ip_to_int'),
('J-20','zweite Pruefstelle meldet den Text des Owners',r'_problem\b|is_offered_channel|require_stack_env_file|Not a (valid|channel)|Invalid '),
('J-25','Archiv mit Rechten entpacken',r'\btar (-|--)|unpack|extract|same-owner|numeric-owner|same-permissions|xattrs'),
('J-27','.env.local nie schreiben',r'env\.local'),
('J-31a','Art eines Image-Tags',r'is_release_tag|is_commit_image_tag|is_fixed_image_tag|sha-\*|v\[0-9\]|tag_final|tag_prerelease|tag_commit'),
('J-31b','Code und Images passen zusammen',r'require_images_fit|channel_images_commit|channel_stack_commit|channel_ref_commit|image\.revision|opencontainers'),
('J-33','Installation ueber Installation: Kopie und Rueckweg',r'install_exit|SETTINGS_COMPLETE|settings_copy|kept_files|previous settings|put.* back|cp -a'),
('J-35','Root- und Rollenpruefung',r'EUID|id -u|require_root|require_primary_dir|install_dir_is|COMMAND_CHANGES_HOST|need.*root'),
('J-38','Datei unter neuem Namen sichern',r'\.bak|copy_file|backup_file|cp (-|--)|install -m|\.old\b|-rolledback'),
('J-39','Ablaufsperre, Units ueberleben Docker-Stop',r'flock|operation_lock|run_without_operation_lock|let_units_start|STACK_STOPPED_BY_DOCKER|WantedBy'),
('J-40','Archiv vor dem Anhalten pruefen',r'tar -t|archive_is|verify.*archive|check.*archive|listing|restore_(check|verify|test)'),
('J-42','Buildx pruefen und installieren',r'buildx'),
('J-48','nur eigene Schluessel zuruecksetzen',r'env_keys_snapshot|_ENV_CHANGED|_env_keys_set_locked|rollback_env_keys|migrate_snapshot'),
('J-49','alte Daten finden',r'LEGACY_|legacy_|dir_first_entry|old data|/srv/lancache'),
('J-50','alte Konfigurationsdatei nur gueltig uebernehmen',r'config/prod|legacy_config|merge_.*env|retired_ui|old_config|\.env\.d'),
('J-54','lokale Quelle statt zweitem Klon',r'git .*clone|has_local_source|has_usable|rev-parse --git|require_usable_checkout|insteadOf'),
('A-1/C-1','Primary und Secondary schliessen sich aus',r'assert_(primary|secondary)_host_free|same_secondary|host_stack_dirs|dns_container_into'),
('A-2','current erst direkt vor dem Start',r'turn_current|set_active_channel_dir|channel_active_link|ln -s'),
('A-3','<Wurzel>/setup.sh',r'link_top_setup_sh|setup\.sh" "|ln -s'),
('A-8','kranker Start ist ein Fehler',r'health_gate|wait_for_stack_health|wait-healthy|install_healthy|restart_stack_healthy'),
('A-9','Bindeadressen ohne Terminal pruefen',r'choose_(lan_)?bind|stack_binds_into|taken_binds|ss -|port_is_|terminal_available'),
('C-2','Secondary-Einstellungen in <Wurzel>/secondary',r'SECONDARY_SETTINGS_NAME|secondary_settings_dir|stack_settings_dir|stack_dir_of_settings'),
('C-3','neuer Code neben dem alten',r'\.new\b|try_out|tryout|beside|STACK_SETUP_SH|compose .*config -q'),
('C-6','Dienste erst nach gesundem Start',r'enable_stack_units|start_stack_units|host_unit_action|reconcile_auto_update'),
('C-7','Adresse gehoert keinem anderen Geraet',r'arping|address_is|ip neigh|ipv4_link_state|duplicate address'),
('BF-035','Repo-Pfade, die Compose nennt',r'deploy_prod_repo_input_paths|SOT_[A-Z_]+|\.\./\.\./|backup_manifest'),
('J-44','kein set -e, Fehler ausdruecklich',r'set -e|errexit|yes_no_or_die|\|\| true|2>/dev/null')]
def g(*a): return subprocess.run(['git','grep','-nP',*a],capture_output=True,text=True).stdout.splitlines()
def fnmap(t):
    m=[];c='(Ablauf)'
    for l in t.split('\n'):
        x=re.match(r'^(\w+)\(\) [\{\(]',l)
        if x: c=x.group(1)
        m.append(c)
        if re.match(r'^[\}\)]$',l): c='(Ablauf)'
    return m
S=open('setup.sh').read(); F=fnmap(S)
for n,t,p in P:
    h={}
    for l in g(p,'--','setup.sh'):
        _,ln,tx=l.split(':',2)
        if tx.lstrip().startswith('#'): continue
        h[F[int(ln)-1]]=h.get(F[int(ln)-1],0)+1
    o={}
    for l in g(p,'--',':!setup.sh',':!.setup-sh-arbeitsstand',':!docs/release*'):
        f=l.split(':',1)[0]; o[f]=o.get(f,0)+1
    b=len(g(p,'65a77979','--','setup.sh'))
    print(f'## {n} {t}\nMuster: `{p}`\nsetup.sh ({sum(h.values())}, Basis {b}): '+', '.join(f'{k}'+(f'×{v}' if v>1 else '') for k,v in h.items()))
    print('andere: '+', '.join(f'{k}×{v}' for k,v in sorted(o.items(),key=lambda x:-x[1])[:9])+'\n')
