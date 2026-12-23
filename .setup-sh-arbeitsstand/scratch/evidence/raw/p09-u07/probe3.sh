#!/bin/bash
. /p/p09-u07/kopf2.sh
rm -rf $L; mkdir -p $L; rm -f /etc/systemd/system/* /w/units/*
N=150 T=200 K=25 PAT='✗|⚠|▶|Waiting|healthy|started' lauf "i1 ganze Installation mit Host-Diensten" "sh -c '$PIPE install latest'"
sed 's/^/  Unit: /' /w/unit.log | head -5
rm -rf $L; mkdir -p $L; rm -f /etc/systemd/system/* /w/units/*; touch /w/krank
N=150 T=200 K=14 PAT='✗|⚠|Starting stack|healthy' lauf "i2 Installation, Stack wird nicht gesund" "sh -c '$PIPE install latest'"
