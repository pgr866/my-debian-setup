#!/bin/bash
set -e

# Usage: setup_plasma.sh [WALLPAPER]
# WALLPAPER (optional): a file in the repository root or a URL. No wallpaper is set by default.

# Update the local package index
sudo apt-get update

# Install utilities for downloading and extracting files
sudo apt-get install -y --no-install-recommends wget ca-certificates xz-utils

# Optional wallpaper argument and base URL of the repository raw files
WALLPAPER="$1"
REPO="https://raw.githubusercontent.com/pgr866/my-debian-setup/main"
DATA=~/.local/share

# Download the chosen wallpaper first, so a wrong argument fails before anything is installed
if [ -n "$WALLPAPER" ]; then
    case "$WALLPAPER" in http://*|https://*) url="$WALLPAPER" ;; *) url="$REPO/$WALLPAPER" ;; esac
    mkdir -p "$DATA/wallpapers"
    wget -nv --tries=3 -O "$DATA/wallpapers/wallpaper.png" "$url" ||
        { rm -f "$DATA/wallpapers/wallpaper.png"; exit 1; }
else
    rm -f "$DATA/wallpapers/wallpaper.png"
fi

# Minimal KDE Plasma: desktop, login manager, settings (with display configuration), file manager and terminal
sudo apt-get install -y --no-install-recommends plasma-desktop sddm systemsettings kscreen dolphin konsole

# Install kcmshell6, so settings pages opened outside System Settings (Trash, Breeze style...) work
sudo apt-get install -y --no-install-recommends libkf6kcmutils-bin

# Install KDE Wallet PAM module and plugins for automatic keyring unlock at login
sudo apt-get install -y --no-install-recommends libpam-kwallet5 libqca-qt6-plugins

# Use KWallet for app passwords
mkdir -p ~/.config/systemd/user
ln -sf /dev/null ~/.config/systemd/user/gnome-keyring-daemon.socket
ln -sf /dev/null ~/.config/systemd/user/gnome-keyring-daemon.service
printf '[D-BUS Service]\nName=org.freedesktop.secrets\nExec=/usr/bin/kwalletd6\n' |
    install -Dm644 /dev/stdin ~/.local/share/dbus-1/services/org.freedesktop.secrets.service

# Never start KAccess (keyboard accessibility daemon: sticky keys, slow keys, visual bell)
ln -sf /dev/null ~/.config/systemd/user/plasma-kaccess.service

# Install system font Inter
sudo apt-get install -y --no-install-recommends fonts-inter

# Install image format support (WebP, TIFF)
sudo apt-get install -y --no-install-recommends qt6-image-formats-plugins

# Install image thumbnails
sudo apt-get install -y --no-install-recommends kio-extras

# Install video thumbnails
sudo apt-get install -y --no-install-recommends ffmpegthumbs

# Install PDF and RAW thumbnails
sudo apt-get install -y --no-install-recommends kdegraphics-thumbnailers ghostscript

# Install image viewer
sudo apt-get install -y --no-install-recommends gwenview

# Install video player
sudo apt-get install -y --no-install-recommends haruna

# Install archive manager
sudo apt-get install -y --no-install-recommends ark

# Install partition manager
sudo apt-get install -y --no-install-recommends partitionmanager

# Install bootable USB creator
sudo apt-get install -y --no-install-recommends isoimagewriter

# Install screenshot tool
sudo apt-get install -y --no-install-recommends kde-spectacle

# Install system monitor
sudo apt-get install -y --no-install-recommends plasma-systemmonitor

# Setup Wi-Fi
sudo apt-get install -y --no-install-recommends plasma-nm
printf 'auto lo\niface lo inet loopback\n' | sudo install -m644 /dev/stdin /etc/network/interfaces

# Setup Bluetooth
sudo apt-get install -y --no-install-recommends bluedevil libspa-0.2-bluetooth
printf '[Service]\nExecStart=\nExecStart=/usr/libexec/bluetooth/obexd -P irmc,pbap\n' |
    sudo install -Dm644 /dev/stdin /etc/systemd/user/obex.service.d/no-phonebook.conf

# Setup screen sharing on Wayland
sudo apt-get install -y --no-install-recommends xdg-desktop-portal-kde

# Setup sound (rtkit gives PipeWire realtime priority to avoid audio crackles under load)
sudo apt-get install -y --no-install-recommends plasma-pa wireplumber rtkit

# Setup hardware video decoding on AMD GPUs (VA-API)
sudo apt-get install -y --no-install-recommends mesa-va-drivers

# Setup battery status
sudo apt-get install -y --no-install-recommends upower

# Setup screen brightness control and energy profiles
sudo apt-get install -y --no-install-recommends powerdevil

# Disable automatic suspend and screen off on inactivity
for profile in AC Battery LowBattery; do
    kwriteconfig6 --file powerdevilrc --group $profile --group SuspendAndShutdown --key AutoSuspendAction 0
    kwriteconfig6 --file powerdevilrc --group $profile --group Display --key DimDisplayWhenIdle false
    kwriteconfig6 --file powerdevilrc --group $profile --group Display --key TurnOffDisplayWhenIdle false
done

# Sets up my custom desktop theme for the current user
# Download the latest versions
rm -rf /tmp/mytheme
mkdir -p /tmp/mytheme
cd /tmp/mytheme
wget -O "Carl.colors" "https://gitlab.com/jomada/carl/-/raw/HEAD/color-schemes/Carl.colors"
wget -O "utterly.tar.gz" "https://github.com/HimDek/Utterly-Round-Plasma-Style/archive/HEAD.tar.gz"
wget -O "papirus.tar.gz" "https://github.com/PapirusDevelopmentTeam/papirus-icon-theme/archive/HEAD.tar.gz"
wget -O "bibata.tar.xz" "https://github.com/ful1e5/Bibata_Cursor/releases/latest/download/Bibata-Modern-Classic.tar.xz"

rm -rf "$DATA/aurorae/themes/Utterly-Round-Dark" "$DATA/icons/Papirus" ~/.icons/Bibata-Modern-Classic
mkdir -p "$DATA/color-schemes" "$DATA/aurorae/themes" "$DATA/icons" ~/.icons
cp Carl.colors "$DATA/color-schemes/"
tar xzf utterly.tar.gz -C "$DATA/aurorae/themes" --wildcards \
    --transform 's|^.*/aurorae/dark/translucent|Utterly-Round-Dark|' '*/aurorae/dark/translucent'
tar xzf papirus.tar.gz -C "$DATA/icons" --wildcards --strip-components=1 '*/Papirus'
tar xJf bibata.tar.xz -C ~/.icons

cd ~
rm -rf /tmp/mytheme

# Settings: look and feel, window behavior, Dolphin and file dialogs
fd="KFileDialog Settings"

QT_QPA_PLATFORM=offscreen plasma-apply-colorscheme Carl || true
dbus-send --session --type=signal /KGlobalSettings org.kde.KGlobalSettings.notifyChange int32:0 int32:0 || true
kwriteconfig6 --file plasmarc --group Theme --key name default
kwriteconfig6 --file kdeglobals --group Icons --key Theme Papirus
for key in font menuFont toolBarFont smallestReadableFont; do
    kwriteconfig6 --file kdeglobals --group General --key $key "Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
done
kwriteconfig6 --file kdeglobals --group WM --key activeFont "Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
dbus-send --session --type=signal /KGlobalSettings org.kde.KGlobalSettings.notifyChange int32:1 int32:0 || true
kwriteconfig6 --file kcminputrc --group Mouse --key cursorTheme Bibata-Modern-Classic
kwriteconfig6 --file kcminputrc --group Mouse --key cursorSize 20
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.kwin.aurorae
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme __aurorae__svg__Utterly-Round-Dark
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft "N"
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight "IAX"
kwriteconfig6 --file auroraerc --group Utterly-Round-Dark --key ButtonSize 0
kwriteconfig6 --file ksplashrc --group KSplash --key Engine none

kwriteconfig6 --file kwinrc --group Effect-overview --key BorderActivate 9
kwriteconfig6 --file kwinrc --group Plugins --key magiclampEnabled true
kwriteconfig6 --file kwinrc --group Plugins --key squashEnabled false

kwriteconfig6 --file dolphinrc --group IconsMode --key PreviewSize 48
kwriteconfig6 --file dolphinrc --group "$fd" --key "Places Icons Auto-resize" false
kwriteconfig6 --file dolphinrc --group "$fd" --key "Places Icons Static Size" 22

kwriteconfig6 --file systemsettingsrc --group systemsettings_sidebar_mode --key HighlightNonDefaultSettings true

# Start with an empty session at login
kwriteconfig6 --file ksmserverrc --group General --key loginMode emptySession

# Shortcuts: launcher on Meta+A (freed from "next activity") and Overview on Meta
kwriteconfig6 --file kglobalshortcutsrc --group plasmashell --key "activate application launcher" $'Meta+A\tAlt+F1,Meta\tAlt+F1,Activate Application Launcher'
kwriteconfig6 --file kglobalshortcutsrc --group plasmashell --key "next activity" "none,none,Walk through activities"
kwriteconfig6 --file kglobalshortcutsrc --group kwin --key Overview "Meta,Meta+W,Toggle Overview"

# GTK apps: global menu
sudo apt-get install -y --no-install-recommends appmenu-gtk3-module gsettings-desktop-schemas
kwriteconfig6 --file ~/.config/gtk-3.0/settings.ini --group Settings --key gtk-modules appmenu-gtk-module
kwriteconfig6 --file ~/.config/gtk-3.0/settings.ini --group Settings --key gtk-shell-shows-menubar 1

# Lock screen: no automatic lock on inactivity
kwriteconfig6 --file kscreenlockerrc --group Daemon --key Autolock false

# Login screen (SDDM): Breeze theme, same look as the lock screen
sudo apt-get install -y --no-install-recommends sddm-theme-breeze

# Login screen (SDDM): Wayland greeter, so no Xorg stays running just for the login screen
printf '[General]\nDisplayServer=wayland\n\n[Wayland]\nCompositorCommand=kwin_wayland --drm --no-lockscreen --no-global-shortcuts --locale1\n' |
    sudo install -Dm644 /dev/stdin /etc/sddm.conf.d/10-wayland-greeter.conf

# Lock and login screens: the desktop wallpaper, if one was chosen
wallpaper=$DATA/wallpapers/wallpaper.png
if [ -f "$wallpaper" ]; then
    kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General \
        --key Image "file://$wallpaper"
    sudo install -Dm644 "$wallpaper" /usr/local/share/wallpapers/wallpaper.png
    printf '[General]\nbackground=/usr/local/share/wallpapers/wallpaper.png\n' |
        sudo tee /usr/share/sddm/themes/breeze/theme.conf.user >/dev/null
fi

# Makes the panels of the default Plasma style (Breeze) transparent, black only when a window is maximized.
system_theme=/usr/share/plasma/desktoptheme/default
user_theme=~/.local/share/plasma/desktoptheme/default
rm -rf "$user_theme"
mkdir -p "$user_theme"
cp "$system_theme/metadata.json" "$system_theme/plasmarc" "$user_theme"
kwriteconfig6 --file "$user_theme/plasmarc" --group ContrastEffect --key enabled false
kwriteconfig6 --file "$user_theme/plasmarc" --group BlurBehindEffect --key enabled false
for variant in widgets translucent/widgets solid/widgets; do
    color=transparent
    [ "$variant" = solid/widgets ] && color="#000000"
    system_file=$(ls "$system_theme/$variant"/panel-background.svg*)
    user_file=$user_theme/$variant/$(basename "$system_file")
    mkdir -p "$user_theme/$variant"
    zcat -f "$system_file" |
        sed "s/currentColor/$color/g; s/#000000/$color/g" |
        { [ "$color" = transparent ] && sed 's/stop-opacity:[.0-9]*/stop-opacity:0/g' || cat; } |
        { [ "${user_file##*.}" = svgz ] && gzip -9 || cat; } > "$user_file"
done

# Panels and wallpaper: applied now if Plasma is running, otherwise at the first login
session_setup=$DATA/mytheme/session-setup.sh
mkdir -p "$DATA/mytheme"
cat > "$session_setup" <<'EOF'
#!/bin/bash
set -e
rm -rf ~/.config/autostart/mytheme-setup.desktop ~/.local/share/mytheme

# Apply window button layout for GTK apps
gsettings set org.gnome.desktop.wm.preferences button-layout 'menu:minimize,maximize,close'

# Apply system font for GTK apps
gsettings set org.gnome.desktop.interface font-name 'Inter 10'

# Red, yellow and green window buttons
kwriteconfig6 --file kdeglobals --group Colors:Window --key ForegroundNegative "218,68,83"
kwriteconfig6 --file kdeglobals --group Colors:Window --key ForegroundNeutral "246,116,0"
kwriteconfig6 --file kdeglobals --group Colors:Window --key ForegroundPositive "39,174,96"

dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure

# Desktop wallpaper, if one was chosen
if [ -f ~/.local/share/wallpapers/wallpaper.png ]; then
    plasma-apply-wallpaperimage ~/.local/share/wallpapers/wallpaper.png
fi

# Bottom dock and top bar
dock_id=$(dbus-send --session --type=method_call --print-reply=literal --dest=org.kde.plasmashell \
    /PlasmaShell org.kde.PlasmaShell.evaluateScript string:'
panels().forEach(function (panel) { panel.remove(); });

var dock = new Panel;
dock.location = "bottom";
dock.height = 40;
dock.hiding = "dodgewindows";
dock.lengthMode = "fit";
var tasks = dock.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", "applications:brave-browser.desktop,preferred://filemanager,applications:org.kde.konsole.desktop,applications:com.microsoft.VSCode.desktop,applications:com.anthropic.Claude.desktop,applications:spotify.desktop,applications:discord.desktop");
dock.addWidget("org.kde.plasma.trash");

var bar = new Panel;
bar.location = "top";
bar.height = 20;
bar.floating = false;
bar.addWidget("org.kde.plasma.appmenu");
bar.addWidget("org.kde.plasma.panelspacer");
bar.addWidget("org.kde.plasma.notifications");
bar.addWidget("org.kde.plasma.digitalclock");
bar.addWidget("org.kde.plasma.panelspacer");
var systray = bar.addWidget("org.kde.plasma.systemtray");
var tray = desktopById(systray.readConfig("SystrayContainmentId"));
tray.currentConfigGroup = ["General"];
tray.writeConfig("knownItems", "org.kde.plasma.notifications");
tray.writeConfig("extraItems", "org.kde.plasma.manage-inputmethod,org.kde.plasma.bluetooth,org.kde.plasma.battery,org.kde.plasma.devicenotifier,org.kde.plasma.clipboard,org.kde.plasma.volume,org.kde.plasma.cameraindicator,org.kde.plasma.brightness,org.kde.plasma.mediacontroller,org.kde.plasma.keyboardlayout,org.kde.plasma.networkmanagement");
var kicker = bar.addWidget("org.kde.plasma.kicker");
kicker.currentConfigGroup = ["General"];
kicker.writeConfig("alignResultsToBottom", "false");
kicker.writeConfig("showRecentApps", "false");
kicker.writeConfig("showRecentDocs", "false");
kicker.writeConfig("useExtraRunners", "false");
print(dock.id);
')

# Dock: always transparent. Top bar: adaptive (transparent, black when a window is maximized)
dock_id=$(echo "$dock_id" | tr -dc '0-9')
kwriteconfig6 --file plasmashellrc --group PlasmaViews --group "Panel $dock_id" --key panelOpacity 2

# Launcher favorites: only System Settings
favorites() {
    dbus-send --session --type=method_call --dest=org.kde.ActivityManager /ActivityManager/Resources/Linking \
        org.kde.ActivityManager.ResourcesLinking."$1" string:org.kde.plasma.favorites.applications string:"$2" string::global
}
favorites LinkResourceToActivity applications:systemsettings.desktop
for resource in $(python3 -c "import os, sqlite3; [print(r) for r, in sqlite3.connect('file:' + os.path.expanduser('~/.local/share/kactivitymanagerd/resources/database') + '?mode=ro', uri=True).execute(\"SELECT targettedResource FROM ResourceLink WHERE initiatingAgent = 'org.kde.plasma.favorites.applications' AND usedActivity = ':global' AND targettedResource != 'applications:systemsettings.desktop'\")]"); do
    favorites UnlinkResourceFromActivity "$resource"
done

# Restart plasmashell once, so it reloads the Plasma style, icons, panels and their opacity
rm -rf ~/.cache/ksvg-elements* ~/.cache/plasma_theme_*
systemctl --user restart plasma-plasmashell
EOF

if pgrep -u "$USER" -x plasmashell >/dev/null; then
    bash "$session_setup"
else
    mkdir -p ~/.config/autostart
    printf '[Desktop Entry]\nType=Application\nName=MyTheme setup\nExec=bash %s\n' "$session_setup" \
        > ~/.config/autostart/mytheme-setup.desktop
fi

echo "Done. KDE Plasma has been customized. Log out and back in so everything picks up the changes."
