. /p/lib.sh; net
for v in alt neu; do lab_new $v; cp /src/docker-compose.yml deploy/prod/; cp /src/sot.yml .github/yaml/build-manifest.yml; mkdir -p services/ui/nginx services/dns services/ui/src/{templates,lang,static}; echo x > services/ui/nginx/public_suffix_list.dat; echo x > services/dns/cdn-domains.txt; env_std > $D/.env
echo "== $v"; f "deploy_prod_repo_input_paths $D"; echo "rc=$?"; done
