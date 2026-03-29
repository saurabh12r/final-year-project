/**
 * Firebase Cloud Functions entry — SOS Emergency App.
 */
import { getApps, initializeApp } from "firebase-admin/app";

if (!getApps().length) {
  initializeApp();
}

export { onSOSUpdate } from "./sosHistory";
export { onSosRequestCreated } from "./sosFcm";
