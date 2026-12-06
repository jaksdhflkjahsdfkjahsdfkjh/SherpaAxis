# Installation and device checks

The main window shows Connected or Not connected at the top right. Firmware
warnings appear there only when the detected hardware/firmware is outside the
analyzed PE0/017 combination. Firmware 017 is the supported controller firmware,
not a Windows driver version. Older PE0 firmware gets an update suggestion;
newer or unknown firmware gets a compatibility warning, not an automatic downgrade.

Settings → Device and output status checks controller identity, the matching
vJoy 2.2.2 driver/runtime SDK, a dedicated virtual device and its X/Y/Z ranges,
and the startup calibration-recovery gate. These checks read identity/descriptors;
they do not calibrate, save controller settings, acquire a virtual device or send
pedal reports. Checks start in the background at launch and when the live connection
or FEEL-VR Control status changes. Settings reuses the latest results; switching
tabs does not repeat these checks. Use Check again to refresh them after external
driver or vJoy configuration changes. Automatic setup also refreshes the results.

The first successful automatic acquisition picks the lowest free pedal-only ID
from 1–16 and stores it per user in `virtual-device.txt`. A busy device 1 does not
prevent initial use of 2 or later. Reconnects keep the remembered ID, even when it
is busy, to avoid invalidating simulator bindings. Other feeders must close to
release it. A changed descriptor is never silently replaced.

Automatic vJoy setup pauses live output, runs an elevated helper, and resumes only
after the helper finishes and the recovery gate permits it. It creates an unused
ID with X/Y/Z, zero buttons/POVs and no force feedback. A missing remembered ID is
recreated at that same number. Existing descriptors are preserved, including if
another process creates the ID between inspection and creation: the upstream
helper is called without its overwrite flag. Driver state is queried again after
creation; helper exit code zero alone is insufficient evidence of success.
Setup helper returns 0 for verified readiness, 3010 when configuration is not yet
active and a restart/recheck is required, and 1 for other setup failures. No
normal single-instance activation or pedal input/output runs in the helper.

Settings also offers Configure vJoy, Windows controller test (`joy.cpl`) and a
localized setup guide. Game axis bindings still require the game's own controls
screen: X throttle, Y brake, Z clutch from the selected vJoy device. SherpaAxis
does not edit games' configuration or hide physical devices.

## Firmware updates

Settings → Firmware update now supports the reviewed PE0017 vendor image through
bundled ST DfuSe tools, with file validation, controller/USB-port checks,
hardware-settings backup, durable recovery journal, programming-result and
reconnect checks. PE0 restarts after download, so byte readback is not performed.
After Flash the app waits for reconnection, restores and saves the pre-update
calibration when needed, then checks controller identity, firmware, USB port and
calibration. Output resumes only after these checks pass; the dialog ends with
OK. Setup includes DfuSe and stages its signed USB driver. It does
not download firmware through the vendor's old HTTP endpoint or downgrade newer
firmware. See [firmware updates](firmware.md) for operation, recovery and the
outstanding physical acceptance test. No firmware is flashed during startup/setup.

## Controller identity and duplicate input

The per-user Windows joystick OEM name is set to `FEEL-VR Pedals One (SherpaAxis)`
only while the selected pedal descriptor is the sole configured vJoy slot. A
previous name is retained for uninstall and restored when multiple slots are
detected on acquisition. Driver product strings and device GUIDs are unchanged.

Setup includes the signed HidHide 1.5.230 installer and its prerequisites. At
startup and reconnect, SherpaAxis adds its executable to the allow-list and hides
only present gaming nodes matching `HID\VID_0483&PID_A2EA&Col01\...`. It never hides
the USB parent, vendor configuration collection, wheels or virtual controller.
Hiding requires an available dedicated virtual device. Settings can disable it.

Changes owned by SherpaAxis are journaled in
`%LOCALAPPDATA%\SherpaAxis\physical-pedal-visibility.json` before driver writes.
Normal exit removes those additions after restoring hardware calibration.
Pre-existing entries and shared configuration are preserved; an inverted list
or a disabled cloak with unrelated entries needs manual review. The released
driver lacks the newer session API, so cleanup after a crash occurs when
SherpaAxis next opens/exits, or through HidHide Configuration Client. Already-open
game handles may require restarting the game or reconnecting the pedals.

## Build and test the installer

```powershell
./tools/Build-SetupPackage.ps1
```

The script publishes a self-contained Windows x64 application, validates the
signed upstream vJoy and HidHide installers and compiles `publish/v<version>/Setup.exe` with Inno Setup
6.7.3. Firmware and DfuSe payload hashes and the USB driver's publisher signatures
are checked before publishing. The build-only compiler is extracted from a pinned NuGet archive and its
publisher signature is checked; no compiler is installed on the user's PC.
Supply `-VJoyInstaller` to reuse a downloaded prerequisite, `-CompilerPath` to use
an existing compiler, and `-Version` to set the application and setup version.
Building does not install or configure drivers.

Each version has its own folder, for example `publish/v1.1.1/`, containing
`Setup.exe`, `SherpaAxis-win-x64.zip`, `SHA256SUMS.txt` and the self-contained
application in `app/`. The checksums cover both downloadable files. Rebuilding
the same version replaces its generated app files and artifacts; other versions
remain available. Prerequisite downloads are cached in
`research/tools/setup-prerequisites/` and validated on each build.
The entire ignored `publish/` directory can be deleted and regenerated. Installed
applications, profiles, settings and calibration backups are stored elsewhere.

The ZIP has one top-level `SherpaAxis/` folder, so "Extract here" keeps all app
files together. Open that folder and run `SherpaAxis.App.exe`.
It also contains the verified upstream vJoy and HidHide installers under
`Prerequisites/`, DfuSe tools and its USB driver under `Tools/DfuSe/`, firmware,
licenses and `START-HERE.txt` with setup instructions. These ZIP-only
prerequisite copies are added after Setup compilation, so they are not duplicated
inside the installed application. On first ZIP launch, a language chooser saves
English or Ukrainian for both setup and the app without changing other preferences.
Closing the chooser exits before installation. The following setup window
requests administrator approval and installs missing components offline before
normal pedal input starts. Payload hashes are checked against pinned values and
the embedded DfuSe manifest. An elevated helper stages DfuSe with PnPUtil and runs
the existing virtual-device configuration helper, preserving existing descriptors.

The helper reports progress and results under `%ProgramData%\SherpaAxis\Prerequisites`.
Driver installers have five-minute deadlines; driver staging and virtual-device
setup have one-minute deadlines. A timeout does not kill a driver installation or
start another copy. The recorded process ID and start time block retries while
that installer remains alive. Restart requests stop the app launch; opening it
after restarting completes virtual-device setup. The ZIP still contains the
original installers for manual repair. Setup.exe installations use their existing
installer flow and do not enter the ZIP bootstrap.

Run `Setup.exe` on Windows 10 22H2 or Windows 11 on x64 Intel/AMD hardware. Setup
requests administrator approval, installs the app into Program Files, creates a
Start menu shortcut and registers a Windows uninstaller. The .NET runtime is
included. An existing Windows startup entry for the installing user is updated
to the installed executable; startup is not enabled automatically. vJoy is
installed when missing; an existing incompatible driver is
preserved and reported for repair. Existing virtual devices are preserved.
Setup waits up to five minutes for the bundled vJoy installer and writes its log
next to the Setup log with a `.vjoy.log` suffix. If the time limit is reached,
Setup stops before installing the app and lets the driver installer finish.
If vJoy remains stuck, restart Windows. Before retrying, close controller apps
and games and temporarily disconnect pedals and other game controllers.

Setup runs the app's configuration helper without starting normal pedal input
or output. If the driver or device setup requires a restart, a one-time SYSTEM
boot task finishes configuration after Windows restarts. The task executes only
the installed helper from the protected Program Files directory, removes itself
on success and is removed on uninstall. It does not restart Windows by itself.
Failures are logged to `%PROGRAMDATA%/SherpaAxis/device-setup.log`. A failed
configuration returns a nonzero setup exit code and explains recovery through
Settings; the installed app remains available with its uninstaller.

Uninstall through Windows Settings → Apps. Saved data is retained by default.
The uninstaller asks whether to remove drivers installed by SherpaAxis; No is the
default. Silent uninstall also keeps drivers unless `/REMOVEOWNEDDRIVERS=1` is
explicitly supplied. ZIP users exit the app and run `Uninstall.exe`, choose
English or Ukrainian, then continue to the removal window, which offers
the same optional driver removal, restores input visibility and removes this
copy's startup entry. The ZIP file manifest removes only unchanged packaged
files, preserves additional/modified files and rejects paths through links.

Both uninstallers offer separate, opt-in saved data removal. It deletes the signed-in
desktop account's `%LOCALAPPDATA%\SherpaAxis` directory (including profiles,
preferences, bindings, sensor references, logs and calibration/firmware recovery
backups), `%PROGRAMDATA%\SherpaAxis`, and SherpaAxis's own HKCU/HKLM software keys.
The desktop account is resolved separately from the administrator credentials used
for elevation. If its identity or profile cannot be verified, cleanup stops without
using the administrator's profile as a fallback.
Input visibility, the controller display name and this copy's startup entry are
restored or removed for that same desktop account before uninstalling;
selected driver removal runs before its ownership records are cleared. The fixed
SherpaAxis deferred setup task is also removed. Exported files outside managed app
folders and Windows driver configurations remain. Complete pending recovery or
export required backups before choosing this permanent deletion.
Removing saved data also clears driver ownership records. If the drivers are kept,
later SherpaAxis installations treat them as pre-existing components.

Silent uninstall keeps data unless `/REMOVESAVEDDATA=1` is supplied. This option is
independent of `/REMOVEOWNEDDRIVERS=1`. Cleanup validates both fixed data trees
before deleting anything and refuses filesystem links or an app running inside its
own data folder. A cleanup error retains the app for retry. ZIP cleanup avoids
recreating the removed LocalAppData folder for its completion log.
Locked files are checked before deletion, and ownership registration is retained
until both data trees have been removed. A later filesystem error may leave a
partially cleared data folder; retrying completes cleanup without losing the
remaining ownership records.

Starting with v1.2.1, successful first-time driver installations are recorded in
the protected machine registry under `HKLM\SOFTWARE\SherpaAxis\Prerequisites`.
Records include published INF names and SHA-256 fingerprints. vJoy's uninstaller
and the HidHide product version are also checked. Setup records fingerprints
before finalizing ownership so a later replacement cannot be adopted. Pre-existing
components are not adopted, including drivers installed by older SherpaAxis
versions with no record. Removal preserves externally changed components, uses
vendor uninstallers and PnPUtil without forced removal, and retains ownership on
failure for retry. Other apps can share these drivers; removal remains opt-in.

The setup wizard supports English
and Ukrainian and can create an optional desktop shortcut. Automated deployments
can use `/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /RESTARTEXITCODE=3010 /LOG`.

~~~powershell
./tools/Test-SetupPackage.ps1
~~~

Installer checks compile a separate fixture with mock executables and use a
private directory and an isolated per-user uninstall entry. They cover fresh
installation, upgrades, profile preservation, uninstall, existing-driver reuse,
prerequisite integrity and installation failures, DfuSe driver staging, and restart paths. They
do not run the real driver installer, change virtual devices, or register a
SYSTEM task. Native SDK startup inspection has a separate opt-in regression
check that reads device metadata and verifies one hidden SDK window under
concurrent calls. The full input/output hardware test remains opt-in.

The generated setup executable is unsigned; publisher signing is deferred.
On October 22, 2026, the maintainer reported successful clean-PC installation,
reboot and uninstall testing; physical firmware flashing with automatic calibration
restoration and pedal-output checks; longer racing/standby/reconnect drift tests;
and upgrades preserving profiles, auto-load, bindings, language and startup
preferences. These results cover the tested environment, not every Windows or
controller revision.
