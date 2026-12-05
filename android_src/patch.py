import glob, os, re

base = 'android/app/src/main'

# 1) Kotlin code: replace the default MainActivity with ours (same package)
mf = glob.glob(base + '/**/MainActivity.kt', recursive=True)[0]
pkg = re.search(r'^package\s+(\S+)', open(mf).read(), re.M).group(1)
d = os.path.dirname(mf)
os.remove(mf)
src = open('../android_src/Blocker.kt').read()
open(d + '/Blocker.kt', 'w').write('package ' + pkg + '\n\n' + src)

# 2) Accessibility service config + description
os.makedirs(base + '/res/xml', exist_ok=True)
open(base + '/res/xml/blocker_service.xml', 'w').write('''<?xml version="1.0" encoding="utf-8"?>
<accessibility-service xmlns:android="http://schemas.android.com/apk/res/android"
    android:accessibilityEventTypes="typeWindowStateChanged"
    android:accessibilityFeedbackType="feedbackGeneric"
    android:accessibilityFlags="flagDefault"
    android:canRetrieveWindowContent="false"
    android:notificationTimeout="50"
    android:description="@string/blocker_desc" />
''')
os.makedirs(base + '/res/values', exist_ok=True)
open(base + '/res/values/blocker_strings.xml', 'w').write('''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="blocker_desc">Covers the apps you choose while your Focus timer is running. Focus only checks which app is open. It never reads your screen.</string>
</resources>
''')

# 3) Manifest: permissions, package visibility, service, app label
p = base + '/AndroidManifest.xml'
s = open(p).read()
perms = '''<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_DATA_SYNC" />
    <uses-permission android:name="android.permission.WAKE_LOCK" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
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
            android:name=".BlockerService"
            android:exported="false"
            android:permission="android.permission.BIND_ACCESSIBILITY_SERVICE">
            <intent-filter>
                <action android:name="android.accessibilityservice.AccessibilityService" />
            </intent-filter>
            <meta-data
                android:name="android.accessibilityservice"
                android:resource="@xml/blocker_service" />
        </service>
    '''
s = s.replace('<application', perms + '<application', 1)
s = s.replace('</application>', svc + '</application>', 1)
s = s.replace('android:label="focus_app"', 'android:label="Focus"')
open(p, 'w').write(s)
print('patched, package =', pkg)
