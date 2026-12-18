// Set these public values from the Firebase web app configuration.
const firebaseConfig = {
  apiKey: '',
  appId: '',
  messagingSenderId: '',
  projectId: '',
};

if (firebaseConfig.apiKey && firebaseConfig.appId &&
    firebaseConfig.messagingSenderId && firebaseConfig.projectId) {
  // Opens the tapped notification in the app: an open tab receives its data
  // as a message, a new tab as the `push` query parameter.
  self.addEventListener('notificationclick', (event) => {
    event.stopImmediatePropagation();
    event.notification.close();
    const data = JSON.stringify(event.notification.data?.FCM_MSG?.data ?? {});
    event.waitUntil((async () => {
      const windows = await self.clients.matchAll({type: 'window', includeUncontrolled: true});
      const appWindow = windows.find((client) => new URL(client.url).origin === self.location.origin);
      if (appWindow) {
        await appWindow.focus();
        appWindow.postMessage({lostlyPush: data});
      } else {
        const url = new URL('.', self.location.href);
        url.searchParams.set('push', data);
        await self.clients.openWindow(url.href);
      }
    })());
  });
  importScripts('https://www.gstatic.com/firebasejs/13.4.0/firebase-app-compat.js');
  importScripts('https://www.gstatic.com/firebasejs/13.4.0/firebase-messaging-compat.js');
  firebase.initializeApp(firebaseConfig);
  firebase.messaging();
}
