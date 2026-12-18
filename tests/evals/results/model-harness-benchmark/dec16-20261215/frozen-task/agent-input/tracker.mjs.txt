import { readFileSync, writeFileSync } from 'node:fs';

export function validateTasks(tasks) {
  if (!Array.isArray(tasks)) throw new Error('Tasks must be an array.');
  const ids = new Set();
  for (const task of tasks) {
    if (task === null || typeof task !== 'object' || Array.isArray(task)
      || typeof task.id !== 'string' || task.id.length === 0
      || typeof task.title !== 'string' || task.title.length === 0
      || typeof task.completed !== 'boolean') {
      throw new Error('Each task requires a nonempty string id and title and boolean completed.');
    }
    if (ids.has(task.id)) throw new Error(`Duplicate task ID: ${task.id}`);
    ids.add(task.id);
  }
}

export class TaskTracker {
  constructor(storagePath) {
    this.storagePath = storagePath;
  }

  list() {
    const tasks = JSON.parse(readFileSync(this.storagePath, 'utf8'));
    validateTasks(tasks);
    return tasks;
  }

  add(task) {
    const tasks = [...this.list(), task];
    validateTasks(tasks);
    writeFileSync(this.storagePath, JSON.stringify(tasks, null, 2));
    return task;
  }
}
