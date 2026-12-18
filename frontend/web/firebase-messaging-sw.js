// Set these public values from the Firebase web app configuration.
const firebaseConfig = {
  apiKey: '',
  appId: '',
  messagingSenderId: '',
  projectId: '',
};

if (firebaseConfig.apiKey && firebaseConfig.appId &&
    firebaseConfig.messagingSenderId && firebaseConfig.projectId) {
  self.addEventListener('notificationclick', (event) => {
    event.stopImmediatePropagation();
    event.notification.close();
    event.waitUntil((async () => {
      const windows = await self.clients.matchAll({type: 'window', includeUncontrolled: true});
      const appWindow = windows.find((client) => new URL(client.url).origin === self.location.origin);
      if (appWindow) {
        await appWindow.focus();
      } else {
        await self.clients.openWindow(new URL('.', self.location.href).href);
      }
    })());
  });
  importScripts('https://www.gstatic.com/firebasejs/13.4.0/firebase-app-compat.js');
  importScripts('https://www.gstatic.com/firebasejs/13.4.0/firebase-messaging-compat.js');
  firebase.initializeApp(firebaseConfig);
  firebase.messaging();
}
