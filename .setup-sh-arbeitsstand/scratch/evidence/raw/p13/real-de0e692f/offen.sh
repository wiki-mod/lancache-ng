D=/opt/lancache-ng/nightly/deploy/prod; cd $D
sed -i '/^UI_AUTH_PASSWORD_HASH=/d;/^UI_AUTH_USER=/d;/^UI_AUTH_PASSWORD=/d;s/^ALLOW_INSECURE_UI=.*/ALLOW_INSECURE_UI=true/' .env
printf 'UI_AUTH_USER=\nUI_AUTH_PASSWORD_HASH=\n' >> .env
/opt/lancache-ng/setup.sh update > /u0.log 2>&1; echo "offen: update Exit $?"; grep -aE 'Update needed|Nothing|sign-in|✗' /u0.log | cut -c1-160
