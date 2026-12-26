import sys; sys.path.insert(0,'/opt/lancache_ng/tmp')
from lib_g import *
t=T()
# 5a
t.add('terminal_available','require_terminal'); t.take('ask','_list_answer_ok','ask_list')
t.add('list_items_into','list_answer_into')
t.take('run_kea_dhcp_activation_preflight')
# 5b
a=t.block(t.s,'confirm_experimental_channel'); t.rep(a,t.block(t.D,'is_experimental_channel')+'\n'+t.block(t.D,'confirm_install_channel'))
t.take('choose_lancache_channel','lancache_channel_image_refs')
t.add('is_commit_image_tag','is_fixed_image_tag'); t.take('validate_lancache_image_tag')
t.rep(' && { is_commit_image_tag "${existing_image_tag}" || is_release_tag "${existing_image_tag}"; }',' && is_fixed_image_tag "${existing_image_tag}"') if t.s.count(' && { is_commit_image_tag "${existing_image_tag}" || is_release_tag "${existing_image_tag}"; }')==1 and 'preserve_image_tag}" = "1" ]] \\' not in t.s else t.rep('&& { is_commit_image_tag "${existing_image_tag}" || is_release_tag "${existing_image_tag}"; }; then','&& is_fixed_image_tag "${existing_image_tag}"; then')
t.rep('if is_commit_image_tag "${tag}" || is_release_tag "${tag}"; then','if is_fixed_image_tag "${tag}"; then')
a=t.block(t.s,'plain_digest'); t.rep(a,t.block(t.D,'lancache_image_name')+'\n'+t.block(t.D,'image_digest_into')+'\n'+t.block(t.D,'channel_pins_match'))
t.take('lancache_channel_ref_pass','assert_resolved_image_tag_platform_supported','pin_channel_stack','lancache_image_refs_for_tag','channel_images_commit','channel_stack_commit')
for f in ('registry','prefix'):
    t.take('resolve_lancache_image_'+f); t.drop('validate_lancache_image_'+f)
# 5c
t.rep(t.block(t.s,'lancache_sot_read'),t.block(t.D,'sot_values_at')+'\n'+t.block(t.D,'lancache_sot_read'))
t.take('lancache_release_rows'); t.add('lancache_sot_list','sot_list_keys'); t.take('managed_secret_env_keys','prod_state_keys')
# 5d
t.add('apt_install','apt_index_refresh','rpm_install')
t.rep(t.block(t.s,'apt_docker_compose_is_v2'),t.block(t.D,'first_apt_package')+'\n'+t.block(t.D,'apt_has_compose_v2'))
t.drop('apt_compose_package','apt_buildx_package','resolve_apt_compose_package','rpm_conflicting_docker_packages_for')
t.take('install_packages','install_docker_apt','rpm_conflicting_docker_packages','install_docker_rpm','install_docker_parts','package_name_for_tool')
t.add('install_docker_parts','docker_buildx_packages_into')
t.rep(t.block(t.s,'require_docker_buildx'),t.block(t.D,'docker_buildx_version')+'\n'+t.block(t.D,'require_docker_buildx'))
t.take('ensure_stack_requirements_installed')
b=t.block(t.s,'install_docker_apt_repo')
n=b.replace('apt-get update -y || die "apt-get update failed (exit $?); Docker\'s repository was not added."','apt_index_refresh "Docker\'s repository was not added."').replace('apt-get update -y || die "apt-get update failed after adding Docker\'s repository (exit $?)."','apt_index_refresh "Docker\'s repository was just added."')
assert n.count('apt_index_refresh')==2; t.rep(b,n)
# 5e
t.take('env_value_is_safe')
def konst(txt,first,last):
    L=txt.split('\n'); i=next(k for k,l in enumerate(L) if l.startswith(first)); j=next(k for k,l in enumerate(L) if l.startswith(last))
    while L[i-1].startswith('# '): i-=1
    return '\n'.join(L[i:j+1])
t.rep(konst(t.s,'ENV_UNSAFE_CHARS_TEXT=','ENV_UNSAFE_CHARS_TEXT='),konst(t.D,'readonly ENV_UNSAFE_CHARS=','readonly ENV_UNSAFE_CHARS_TEXT='))
# 5f
t.add('command_available','yes_no_or_die')
const=konst(t.D,'readonly ORIGIN_BRANCHES','readonly ORIGIN_BRANCHES')
t.rep(t.block(t.s,'channel_ref_commit'),const+'\n\n'+t.block(t.D,'git_ref_exists')+'\n'+t.block(t.D,'channel_ref_commit'))
b=t.block(t.s,'sync_repo_to_code_ref')
n=b.replace('git -C "${repo_dir}" rev-parse --verify --quiet "refs/remotes/origin/${ref}" > /dev/null','git_ref_exists "${repo_dir}" "${ORIGIN_BRANCHES}/${ref}"').replace('git -C "${repo_dir}" rev-parse --verify --quiet "refs/heads/${ref}" > /dev/null','git_ref_exists "${repo_dir}" "refs/heads/${ref}"')
assert n.count('git_ref_exists')==2; t.rep(b,n)
t.rep('git -C "${root}" rev-parse --verify --quiet refs/stash > /dev/null','git_ref_exists "${root}" refs/stash')
t.save()
