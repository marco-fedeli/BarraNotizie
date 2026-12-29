#!/bin/sh
# Crea BarraNotizie.app in questa cartella
set -e
cd "$(dirname "$0")"
mkdir -p BarraNotizie.app/Contents/MacOS
cp Info.plist BarraNotizie.app/Contents/Info.plist
swiftc -O BarraNotizie.swift -o BarraNotizie.app/Contents/MacOS/BarraNotizie
echo "Fatto: BarraNotizie.app"
