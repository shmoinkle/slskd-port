# slskd-port

This repository contains the FreeBSD port for [slskd](https://github.com/slskd/slskd).

## Port Overview
- TargetFramework changed from "net10.0" to "net9.0"
- Pulls the React WebUI from precompiled release to minimize build time/complexity.
- Create symlink for `libsqlite3.so` so .NET runtime can use SQLite.
- Customized `slskd.yml.sample`
  - Highlight important settings (volatile, dirs, auth)
  - Uncomment all sections
    - Easier reading (yaml syntax highlighting)
  - Remove the space after all comments
    - Now you need only remove # and modify setting ; keeps yaml valid
  - Override upstream defaults
    - log retention: 180 -> 30 days
	- webui ips: removed IPv6 for better compatability
	- diagnostic level: Info -> Warning

## Updating Port
- Bump **DISTVERSION** and **GH_TAGNAME**
- `make makesum` to pull dists
- Rebuild **Makefile.nuget**
```bash
make extract patch
cd work/slskd-*/src/slskd
dotnet publish
cat obj/project.assets.json | \
  jq -r '.libraries | keys[] | select(contains("/")) | split("/") | "NUGET_DEPENDS+= \(.[0])=\(.[1])"' \
  > ../../../../Makefile.nuget
```

## Building with poudriere
- Setup the overlay (assuming `/home/dev` is the root)
- Test & build
```bash
mkdir -p /home/dev/ports/net-p2p
ln -s /home/dev/slskd-port /home/dev/ports/net-p2p/slskd
poudriere ports -c -p overlay -m null -M /home/dev/ports
poudriere testport -j 14_3 -p main -O overlay net-p2p/slskd
poudriere bulk -C -j 14_3 -p main -O overlay net-p2p/slskd
```

## Notes
- Safe to ignore QA Warnings ; These libraries ARE required
```
Warning: you might not need LIB_DEPENDS on libicuuc.so
Warning: you might not need LIB_DEPENDS on libsqlite3.so
```
