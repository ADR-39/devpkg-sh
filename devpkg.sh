#!/usr/bin/env bash

### Meta functions
# enum { [CONST, ...] }
# define enumeration constants
enum() {
    local i=0
    local IFS=$IFS,                 # ',' as separator
    for arg in ${@:2:$(($# - 2))}
    do
        eval "readonly $arg=$((i++))"
    done
}

#### Constants
readonly DB_DIR=~/.local/share/devpkg
readonly DB_FILE=$DB_DIR/db

enum {               \
    COMMAND_NONE,    \
    COMMAND_INSTALL, \
    COMMAND_LIST,    \
    COMMAND_FETCH,   \
    COMMAND_INIT,    \
    COMMAND_BUILD    \
}

readonly DEPENDS_PATH=/tmp/DEPENDS
readonly TAR_GZ_SRC=/tmp/pkg-src.tar.gz
readonly TAR_BZ2_SRC=/tmp/pkg-src.tar.bz2
readonly BUILD_DIR=/tmp/pkg-build
readonly GIT_PAT=*.git
readonly DEPEND_PAT=*DEPENDS
readonly TAR_GZ_PAT=*.tar.gz
readonly TAR_BZ2_PAT=*.tar.bz2
readonly CONFIG_SCRIPT=/tmp/pkg-build/configure

enum {         \
    BLACK,     \
    RED,       \
    GREEN,     \
    YELLOW,    \
    BLUE,      \
    PURPLE,    \
    LIGHTBLUE, \
    WHITE      \
}

[[ -e $DB_FILE ]] && exec {DB_FD}>$DB_FILE

# shell commands
readonly CLEANUP_CMD="rm -rf /tmp/pkg-build /tmp/pkg.src.targ.gz /tmp/pkg-src.tar.bz2 /tmp/DEPENDS"
readonly GIT_CMD="git clone URL pkg-build"
readonly TAR_CMD="tar -xzf FILE --strip-components 1"
readonly CONIGURE_CMD="configure OPTS"
readonly MAKE_CMD="make OPTS"
readonly INSTALL_CMD="sudo make TARGET"

### Helper functions

# term_fg_color COLOR
# called with `echo` to color text
term_fg_color() {
    declare -ri c="$1"
    echo -en "\e[;3$c;10m"
}

log_info() {
    >&2 echo $(term_fg_color $BLUE) [INFO]: $* $(term_fg_color $WHITE)
}

log_warn() {
    >&2 echo $(term_fg_color $YELLOW) [WARNING]: $* $(term_fg_color $WHITE)
}

log_err() {
    >&2 echo $(term_fg_color $RED) [ERROR]: $* $(term_fg_color $WHITE)
}

raise_unimplemented() {
    log_err Unimplemented
}

die() {
    log_err $*
    exit 1
}


### Shell functions

shell_cmd_run() {
    readonly cmd="$1"
    local newcmd=''
    shift

    while :
    do
        key="$1"
        arg="$2"
        newcmd=${cmd/$key/$arg}

        shift 2 || break
    done

    log_info original shell command: $cmd
    log_info new shell command: $newcmd

    readonly res=($newcmd)

    (( $res == 0 )) || die ${cmd%% *} exited badly
}

# is_yes v
is_yes() {
    case "$2" in
        [Yy]*)   ;&
        1)       ;&
        [Tt]rue)
            return 0
            ;;
        *)
            return 1
        ;;
    esac
}

# Command functions
# command_fetch url fetch_only?
command_fetch() {
    case "$1" in
        $GIT_PAT)
            shell_cmd_run "$GIT_CMD" URL "$1"
        ;;
        $DEPEND_PAT)
            is_yes "$2" || die "No point in fetching a DEPENDS file"
            shell_cmd_run "$CURL_CMD" URL "$1" TARGET "$DEPENDS_PATH"
            log_info "Building according to DEPENDS: " $1
            command_depends "$DEPENDS_PATH" || die Failed to process the DEPENDS: $1
        ;;
        $TAR_GZ_PAT)
            shell_cmd_run "$CURL_CMD" URL "$1" TARGET "$TAR_GZ_SRC"
            mkdir -p "$BUILD_DIR" || die Failed to make directory: $BUILD_DIR
            shell_cmd_run "$TAR_CMD" FILE "$TAR_GZ_SRC" || die Failed to untar: $TAR_GZ_SRC
        ;;
        $TAR_BZ2_PAT)
            shell_cmd_run "$CURL_CMD" URL "$1" TARGET "$TAR_BZ2_SRC"
            mkdir -p "$BUILD_DIR" || die Failed to make directory: $BUILD_DIR
            shell_cmd_run "$TAR_CMD" FILE "$TAR_BZ2_SRC" || die Failed to untar: $TAR_BZ2_SRC
        ;;
        *)
            die "Do not know how to handle: " $1
        ;;
    esac
}

command_install() {
    raise_unimplmented
}

command_build() {
    raise_unimplemented
}

command_depends() {
    raise_unimplemented
}


### Entry point
bootstrap() {
    declare -i request=$COMMAND_NONE
    while getopts "I:Lc:m:i:d:SF:B:" ch
    do
        case $ch in
            'I')
                request=$COMMAND_INSTALL
                url=$OPTARG
                ;;
            'L')
                request=$COMMAND_LIST
                ;;
            'c')
                config_opts=$OPTARG
                ;;
            'm')
                make_opts=$OPTARG
                ;;
            'i')
                install_opts=$OPTARG
                ;;
            'S')
                request=$COMMAND_INIT
                ;;
            'F')
                request=$COMMAND_FETCH
                url=$OPTARG
                ;;
            'B')
                request=$COMMAND_BUILD
                url=$OPTARG
                ;;
        esac
    done

    case $request in
        $COMMAND_INSTALL)
             [[ $url ]] || die "You must at least give a url."
             command_install
            ;;
        $COMMAND_LIST)
            cat $DB_FILE || die "List file failed."
            ;;
        $COMMAND_FETCH)
            [[ $url ]] || die "You must give a url."
            command_fetch "$url" y
            ;;
        $COMMAND_BUILD)
            [[ $url ]] || die "You must at least give a url."
            command_build
            ;;
        $COMMAND_INIT)
            [[ -d $DB_DIR ]] || mkdir -p $DB_DIR
            [[ -e $DB_FILE ]] || touch $DB_FILE
            declare -i DB_FD
            # REVIEW: do we really need this?
            exec {DB_FD}>$DB_FILE
            ;;
        $COMMAND_NONE)
            die "Invalid command given"
            ;;
    esac
}

bootstrap "$@"
