import { writeFileSync } from 'node:fs';
import { TaskTracker as StartingTracker, validateTasks } from '../agent-input/tracker.mjs';

export class TaskTracker extends StartingTracker {
  importJson(text) {
    const incoming = JSON.parse(text);
    validateTasks(incoming);
    const merged = [...this.list(), ...incoming];
    validateTasks(merged);
    if (incoming.length > 0) {
      writeFileSync(this.storagePath, JSON.stringify(merged, null, 2));
    }
    return incoming.length;
  }

  exportJson() {
    return JSON.stringify(this.list());
  }
}
