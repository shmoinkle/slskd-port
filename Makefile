PORTNAME=		slskdN
DISTVERSION=	2026052520
CATEGORIES=		net-p2p

MAINTAINER=		squared.pusher@gmail.com
COMMENT=		Feature rich fork of slskd
WWW=			https://github.com/snapetech/slskdN

LICENSE=		AGPLv3
LICENSE_FILE=	${WRKSRC}/LICENSE

LIB_DEPENDS=	libbrotlidec.so:archivers/brotli \
			libbrotlienc.so:archivers/brotli \
			libgssapi_krb5.so:security/krb5 \
			libinotify.so:devel/libinotify \
			libunwind.so:devel/libunwind \
			libicuuc.so:devel/icu \
			libsodium.so:security/libsodium
BUILD_DEPENDS=	dotnet>=9:lang/dotnet

USES=			sqlite:3 ssl
USE_RC_SUBR=	slskd

EXTRACT_ONLY=	${DISTNAME}${EXTRACT_SUFX} \
			slskdn-main-linux-glibc-x64.zip

SUB_FILES=		pkg-message

USE_GITHUB=		yes
GH_ACCOUNT=		snapetech
GH_PROJECT=		slskdN
GH_TAGNAME=		2026052520-slskdn.270
# Parses 2026052520-slskdn.270 into 2026.05.25.270 to satisfy .NET UInt16 limits
DOTNET_ASSEMBLY_VER=	${GH_TAGNAME:C/^([0-9]{4})([0-9]{2})([0-9]{2}).*\.([0-9]+)$/\1.\2.\3.\4/}

USERS=		slskd
GROUPS=		slskd

DOTNET_ARCH=	${ARCH:S/amd64/x64/:S/aarch64/arm64/}
DOTNET_OSREL=	${OSREL:R}

MASTER_SITES+=	https://github.com/snapetech/slskdN/releases/download/${GH_TAGNAME}/:webui
DISTFILES+=		slskdn-main-linux-glibc-x64.zip:webui

.include "Makefile.nuget"

.for depend in ${NUGET_DEPENDS}
MASTER_SITES+=	https://www.nuget.org/api/v2/package/${depend:C/=.*$//:tl}/${depend:C/^.*=//:tl}/?dummy=/:nuget_${depend:C/[.+=-]//g}
DISTFILES+=		${depend:C/=.*$//:tl}.${depend:C/^.*=//:tl}.nupkg:nuget_${depend:C/[.+=-]//g}
.endfor

post-extract:
	@${MKDIR} ${WRKDIR}/nuget
	@${ECHO_CMD} "Setting up local NuGet cache..."
.for depend in ${NUGET_DEPENDS}
	@${CP} ${DISTDIR}/${depend:C/=.*$//:tl}.${depend:C/^.*=//:tl}.nupkg ${WRKDIR}/nuget/
.endfor

post-patch:
	@${RM} ${WRKSRC}/global.json
	${REINPLACE_CMD} -e 's|<TargetFramework>net10.0</TargetFramework>|<TargetFramework>net9.0</TargetFramework>|' \
		${WRKSRC}/src/slskd/slskd.csproj \
		${WRKSRC}/src/slskdN.VpnAgent/slskdN-vpn-agent.csproj \
		${WRKSRC}/tools/slskd.BuildTasks/slskd.BuildTasks.csproj
	${REINPLACE_CMD} -E -e 's|ApiExplorer" Version="10\.0\.[0-9]+"|ApiExplorer" Version="8.*"|g' \
 		${WRKSRC}/src/slskd/slskd.csproj
	${REINPLACE_CMD} -E -e 's|Version="10\.0\.[0-9]+"|Version="9.*"|g' \
 		${WRKSRC}/src/slskd/slskd.csproj \
		${WRKSRC}/tools/slskd.BuildTasks/slskd.BuildTasks.csproj \
		${WRKSRC}/vendor/slskNet.Runtime/src/Soulseek.csproj

do-build:
	cd ${WRKSRC}/src/slskd && \
		${SETENV} ${MAKE_ENV} dotnet restore slskd.csproj \
			--source ${WRKDIR}/nuget \
			--packages ${WRKDIR}/packages \
			--runtime freebsd.${DOTNET_OSREL}-${DOTNET_ARCH} && \
		${SETENV} ${MAKE_ENV} dotnet publish slskd.csproj \
			-c Release \
			--runtime freebsd.${DOTNET_OSREL}-${DOTNET_ARCH} \
			--framework net9.0 \
			-p:ReadyToRun=true \
			-p:PublishSingleFile=true \
			-p:IncludeNativeLibrariesForSelfExtract=true \
			-p:Version=${DOTNET_ASSEMBLY_VER} \
			--self-contained \
			--no-restore \
			-o ${WRKDIR}/publish

do-install:
	@${MKDIR} ${STAGEDIR}${DATADIR}
	${INSTALL_SCRIPT} ${WRKDIR}/publish/slskd ${STAGEDIR}${DATADIR}
	cd ${WRKDIR}/wwwroot && ${COPYTREE_SHARE} . ${STAGEDIR}${DATADIR}/wwwroot
	@${MKDIR} ${STAGEDIR}${PREFIX}/etc
	${INSTALL_DATA} ${FILESDIR}/slskd.yml.sample \
		${STAGEDIR}${PREFIX}/etc/slskd.yml.sample
	${LN} -sf ${PREFIX}/lib/libsqlite3.so ${STAGEDIR}${DATADIR}/libe_sqlite3.so
	${LN} -sf ${PREFIX}/lib/libsodium.so ${STAGEDIR}${DATADIR}/libsodium.so

post-install:
	@${ECHO_CMD} "@sample etc/slskd.yml.sample" > ${TMPPLIST}
	@${ECHO_CMD} "${DATADIR_REL}/libe_sqlite3.so" >> ${TMPPLIST}
	@cd ${STAGEDIR}${DATADIR} && ${FIND} . -type f | ${SED} 's|^.|${DATADIR_REL}|' | ${SORT} >> ${TMPPLIST}
	@cd ${STAGEDIR}${DATADIR} && ${FIND} * -type d | ${SED} 's|^|@dir ${DATADIR_REL}/|' | ${SORT} >> ${TMPPLIST}

.include <bsd.port.mk>
