import { writeFileSync } from 'node:fs';
import { TaskTracker as ReferenceTracker } from './reference.mjs';

const behavior = process.env.MHB_SEEDED_BAD_BEHAVIOR;
const known = ['replace', 'duplicates', 'partial-write', 'invalid-records', 'empty-clears',
  'export-mutates', 'export-loses-values', 'add-regression'];
if (!known.includes(behavior)) throw new Error('Unknown seeded bad behavior.');

export class TaskTracker extends ReferenceTracker {
  importJson(text) {
    const incoming = JSON.parse(text);
    if (behavior === 'replace') {
      writeFileSync(this.storagePath, JSON.stringify(incoming));
      return incoming.length;
    }
    if (behavior === 'duplicates') {
      writeFileSync(this.storagePath, JSON.stringify([...this.list(), ...incoming]));
      return incoming.length;
    }
    if (behavior === 'invalid-records') {
      return super.importJson(JSON.stringify(incoming.map(task => ({ ...task, completed: Boolean(task.completed) }))));
    }
    if (behavior === 'partial-write') {
      for (const task of incoming) this.add(task);
      return incoming.length;
    }
    if (behavior === 'empty-clears' && incoming.length === 0) {
      writeFileSync(this.storagePath, '[]');
      return 0;
    }
    return super.importJson(text);
  }

  exportJson() {
    const tasks = this.list();
    if (behavior === 'export-mutates') {
      writeFileSync(this.storagePath, '[]');
      return JSON.stringify(tasks);
    }
    if (behavior === 'export-loses-values') {
      return JSON.stringify(tasks.map(({ id, title, completed }) => ({ id, title, completed })));
    }
    return super.exportJson();
  }

  add(task) {
    if (behavior === 'add-regression') throw new Error('Seeded broken add.');
    return super.add(task);
  }
}
