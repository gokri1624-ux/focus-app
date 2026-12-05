import glob, os, re

base = 'android/app/src/main'

# 1) Kotlin code: replace the default MainActivity with ours (same package)
mf = glob.glob(base + '/**/MainActivity.kt', recursive=True)[0]
pkg = re.search(r'^package\s+(\S+)', open(mf).read(), re.M).group(1)
d = os.path.dirname(mf)
os.remove(mf)
src = open('../android_src/Blocker.kt').read()
open(d + '/Blocker.kt', 'w').write('package ' + pkg + '\n\n' + src)

# 2) Manifest: permissions, package visibility, services, app label
p = base + '/AndroidManifest.xml'
s = open(p).read()
s = s.replace('<manifest ', '<manifest xmlns:tools="http://schemas.android.com/tools" ', 1)
perms = '''<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_DATA_SYNC" />
    <uses-permission android:name="android.permission.WAKE_LOCK" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW" />
    <uses-permission android:name="android.permission.PACKAGE_USAGE_STATS" tools:ignore="ProtectedPermissions" />
    <queries>
        <intent>
            <action android:name="android.intent.action.MAIN" />
            <category android:name="android.intent.category.LAUNCHER" />
        </intent>
    </queries>
    '''
svc = '''<service
            android:name="com.pravera.flutter_foreground_task.service.ForegroundService"
            android:foregroundServiceType="dataSync"
            android:exported="false" />
        <service
            android:name=".WatchService"
            android:foregroundServiceType="dataSync"
            android:exported="false" />
    '''
s = s.replace('<application', perms + '<application', 1)
s = s.replace('</application>', svc + '</application>', 1)
s = s.replace('android:label="focus_app"', 'android:label="Focus"')
open(p, 'w').write(s)
print('patched, package =', pkg)
