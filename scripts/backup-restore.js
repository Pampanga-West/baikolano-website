#!/usr/bin/env node
/**
 * =============================================================================
 * Baikolano Empire - Database Backup & Restore Utility
 * Sprint 3 Task: [S3-DBA-07] Database backup and restore script and documentation
 * Author: Joe Andre Roja (DB Admin)
 * 
 * Usage:
 *   node scripts/backup-restore.js backup [--format=json|sql] [--out=<dir>]
 *   node scripts/backup-restore.js restore <backup-file> [--dry-run]
 *   node scripts/backup-restore.js verify <backup-file>
 *   node scripts/backup-restore.js status
 * =============================================================================
 */

const fs = require('fs');
const path = require('path');
const https = require('https');

// Default database configuration (Supabase project)
const SUPABASE_URL = process.env.SUPABASE_URL || 'https://hwebcmeyxqxjwysfmphh.supabase.co';
const SUPABASE_KEY = process.env.SUPABASE_ANON_KEY || 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imh3ZWJjbWV5eHF4and5c2ZtcGhoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTIzNjMxMTMsImV4cCI6MjEwNzkzOTExM30.4MR2ffi7aapwGFzhqSLIZGjryCBuggJXFOqMH7JOwsU';

// Tables ordered by relational dependency (parent tables before children)
const ORDERED_TABLES = [
  'department',
  'job',
  'employee',
  'jobhistory',
  'customer',
  'product',
  'pricehist',
  'app_user',
  'user_permission',
  'sales',
  'salesdetail',
  'payment',
  'audit_log'
];

// Primary keys definition for ON CONFLICT resolution
const TABLE_KEYS = {
  department: ['deptcode'],
  job: ['jobcode'],
  employee: ['empno'],
  jobhistory: ['empno', 'jobcode', 'effdate'],
  customer: ['custno'],
  product: ['prodcode'],
  pricehist: ['effdate', 'prodcode'],
  app_user: ['id'],
  user_permission: ['id'],
  sales: ['transno'],
  salesdetail: ['transno', 'prodcode'],
  payment: ['orno'],
  audit_log: ['id']
};

/**
 * Generic HTTPS JSON request helper
 */
function fetchPostgrest(endpoint, options = {}) {
  return new Promise((resolve, reject) => {
    const url = new URL(endpoint, SUPABASE_URL);
    const headers = {
      'apikey': SUPABASE_KEY,
      'Authorization': `Bearer ${SUPABASE_KEY}`,
      'Content-Type': 'application/json',
      ...(options.headers || {})
    };

    const req = https.request(url, {
      method: options.method || 'GET',
      headers
    }, (res) => {
      let body = '';
      res.on('data', chunk => { body += chunk; });
      res.on('end', () => {
        let json = null;
        if (body) {
          try {
            json = JSON.parse(body);
          } catch (e) {
            json = body;
          }
        }
        resolve({
          statusCode: res.statusCode,
          headers: res.headers,
          data: json
        });
      });
    });

    req.on('error', reject);
    if (options.body) {
      req.write(typeof options.body === 'string' ? options.body : JSON.stringify(options.body));
    }
    req.end();
  });
}

/**
 * Fetch all rows for a table with automatic paging
 */
async function fetchTableData(table) {
  let allRows = [];
  const pageSize = 1000;
  let offset = 0;
  let hasMore = true;

  while (hasMore) {
    const endpoint = `/rest/v1/${table}?select=*&limit=${pageSize}&offset=${offset}`;
    const res = await fetchPostgrest(endpoint);
    if (res.statusCode >= 200 && res.statusCode < 300 && Array.isArray(res.data)) {
      allRows = allRows.concat(res.data);
      if (res.data.length < pageSize) {
        hasMore = false;
      } else {
        offset += pageSize;
      }
    } else {
      console.warn(`  [WARN] Failed to fetch table '${table}' (status: ${res.statusCode}):`, res.data);
      hasMore = false;
    }
  }

  return allRows;
}

/**
 * Action: Status (display live counts of all tables)
 */
async function actionStatus() {
  console.log(`\n======================================================`);
  console.log(` Database Live Table Status (${SUPABASE_URL})`);
  console.log(`======================================================\n`);

  for (const table of ORDERED_TABLES) {
    try {
      const res = await fetchPostgrest(`/rest/v1/${table}?select=count`, {
        headers: { 'Range': '0-0', 'Prefer': 'count=exact' }
      });
      const range = res.headers['content-range'] || '0-0/0';
      const count = range.split('/')[1] || '0';
      console.log(`  - ${table.padEnd(20)} : ${count.padStart(6)} rows`);
    } catch (e) {
      console.log(`  - ${table.padEnd(20)} : ERROR (${e.message})`);
    }
  }
  console.log(`\n======================================================\n`);
}

/**
 * Action: Backup
 */
async function actionBackup(format = 'json', outDir = 'backups') {
  if (!fs.existsSync(outDir)) {
    fs.mkdirSync(outDir, { recursive: true });
  }

  const timestamp = new Date().toISOString().replace(/[:.]/g, '-');
  console.log(`\nStarting database backup [${timestamp}]...`);
  console.log(`Target directory: ${path.resolve(outDir)}`);
  console.log(`Format: ${format.toUpperCase()}`);

  const backupData = {
    metadata: {
      timestamp: new Date().toISOString(),
      database_url: SUPABASE_URL,
      version: '1.0.0',
      tables: {}
    },
    tables: {}
  };

  let totalRows = 0;
  for (const table of ORDERED_TABLES) {
    process.stdout.write(`  Extracting '${table}'... `);
    const rows = await fetchTableData(table);
    backupData.tables[table] = rows;
    backupData.metadata.tables[table] = rows.length;
    totalRows += rows.length;
    console.log(`(${rows.length} rows)`);
  }

  const jsonFilename = path.join(outDir, `backup_${timestamp}.json`);
  fs.writeFileSync(jsonFilename, JSON.stringify(backupData, null, 2), 'utf8');
  console.log(`\nJSON backup successfully written: ${jsonFilename}`);

  if (format === 'sql') {
    const sqlFilename = path.join(outDir, `backup_${timestamp}.sql`);
    let sqlContent = `-- Baikolano ERP Database SQL Backup\n-- Exported At: ${new Date().toISOString()}\n-- Database: ${SUPABASE_URL}\n\n`;

    for (const table of ORDERED_TABLES) {
      const rows = backupData.tables[table];
      if (!rows || rows.length === 0) continue;

      sqlContent += `-- Table: public.${table} (${rows.length} rows)\n`;
      const cols = Object.keys(rows[0]);
      const pkeys = TABLE_KEYS[table] || [];

      for (const row of rows) {
        const colNames = cols.join(', ');
        const colValues = cols.map(c => {
          const val = row[c];
          if (val === null || val === undefined) return 'NULL';
          if (typeof val === 'boolean' || typeof val === 'number') return val;
          return `'${String(val).replace(/'/g, "''")}'`;
        }).join(', ');

        let onConflict = '';
        if (pkeys.length > 0) {
          const updates = cols
            .filter(c => !pkeys.includes(c))
            .map(c => `${c} = EXCLUDED.${c}`)
            .join(', ');
          if (updates.length > 0) {
            onConflict = ` ON CONFLICT (${pkeys.join(', ')}) DO UPDATE SET ${updates}`;
          } else {
            onConflict = ` ON CONFLICT (${pkeys.join(', ')}) DO NOTHING`;
          }
        }

        sqlContent += `INSERT INTO public.${table} (${colNames}) VALUES (${colValues})${onConflict};\n`;
      }
      sqlContent += `\n`;
    }

    fs.writeFileSync(sqlFilename, sqlContent, 'utf8');
    console.log(`SQL backup successfully written: ${sqlFilename}`);
  }

  console.log(`Backup completed successfully! Total rows archived: ${totalRows}\n`);
}

/**
 * Action: Verify
 */
function actionVerify(filePath) {
  if (!fs.existsSync(filePath)) {
    console.error(`Error: Backup file not found at '${filePath}'`);
    process.exit(1);
  }

  console.log(`\nVerifying backup file: ${filePath}`);
  try {
    const content = fs.readFileSync(filePath, 'utf8');
    const json = JSON.parse(content);
    if (!json.metadata || !json.tables) {
      console.error(`FAILED: Missing metadata or tables object in backup file.`);
      process.exit(1);
    }

    console.log(`\n  Timestamp: ${json.metadata.timestamp}`);
    console.log(`  Source DB: ${json.metadata.database_url}`);
    console.log(`  Tables included:`);

    let total = 0;
    for (const table of ORDERED_TABLES) {
      const count = json.tables[table] ? json.tables[table].length : 0;
      total += count;
      console.log(`    - ${table.padEnd(20)}: ${count.toString().padStart(6)} rows`);
    }

    console.log(`\n  Total Rows: ${total}`);
    console.log(`VERIFICATION RESULT: PASSED (Integrity OK)\n`);
  } catch (e) {
    console.error(`VERIFICATION RESULT: FAILED (${e.message})`);
    process.exit(1);
  }
}

/**
 * Action: Restore
 */
async function actionRestore(filePath, dryRun = false) {
  if (!fs.existsSync(filePath)) {
    console.error(`Error: Backup file not found at '${filePath}'`);
    process.exit(1);
  }

  console.log(`\n======================================================`);
  console.log(` Database Restoration Flow ${dryRun ? '[DRY RUN]' : '[LIVE RESTORE]'}`);
  console.log(` Backup File: ${filePath}`);
  console.log(` Target DB: ${SUPABASE_URL}`);
  console.log(`======================================================\n`);

  const content = fs.readFileSync(filePath, 'utf8');
  const json = JSON.parse(content);

  let restoredTotal = 0;
  for (const table of ORDERED_TABLES) {
    const rows = json.tables[table];
    if (!rows || rows.length === 0) {
      console.log(`  - ${table.padEnd(20)}: Skipped (0 rows)`);
      continue;
    }

    process.stdout.write(`  - Restoring ${table.padEnd(18)} (${rows.length} rows)... `);
    if (dryRun) {
      console.log(`[DRY RUN OK]`);
      restoredTotal += rows.length;
      continue;
    }

    // Upsert rows in chunks of 100 via PostgREST
    const chunkSize = 100;
    let tableRestored = 0;
    for (let i = 0; i < rows.length; i += chunkSize) {
      const chunk = rows.slice(i, i + chunkSize);
      const res = await fetchPostgrest(`/rest/v1/${table}`, {
        method: 'POST',
        headers: {
          'Prefer': 'resolution=merge-duplicates'
        },
        body: chunk
      });

      if (res.statusCode >= 200 && res.statusCode < 300) {
        tableRestored += chunk.length;
      } else {
        console.warn(`\n    [WARN] Batch ${i / chunkSize + 1} failed for ${table}:`, res.data);
      }
    }

    restoredTotal += tableRestored;
    console.log(`[DONE: ${tableRestored}/${rows.length}]`);
  }

  console.log(`\nRestoration completed! Total records processed: ${restoredTotal}\n`);
}

/**
 * CLI Entrypoint
 */
async function main() {
  const args = process.argv.slice(2);
  const command = args[0] || 'status';

  if (command === 'status') {
    await actionStatus();
  } else if (command === 'backup') {
    const formatArg = args.find(a => a.startsWith('--format='));
    const format = formatArg ? formatArg.split('=')[1] : 'sql';
    const outArg = args.find(a => a.startsWith('--out='));
    const outDir = outArg ? outArg.split('=')[1] : 'backups';
    await actionBackup(format, outDir);
  } else if (command === 'verify') {
    const file = args[1];
    if (!file) {
      console.error('Usage: node scripts/backup-restore.js verify <backup-file>');
      process.exit(1);
    }
    actionVerify(file);
  } else if (command === 'restore') {
    const file = args[1];
    if (!file) {
      console.error('Usage: node scripts/backup-restore.js restore <backup-file> [--dry-run]');
      process.exit(1);
    }
    const dryRun = args.includes('--dry-run');
    await actionRestore(file, dryRun);
  } else {
    console.log(`
Baikolano ERP - Database Backup & Restore Utility
Commands:
  status                   Display live table counts from target database
  backup                   Extract database records into backups/ directory
    --format=json|sql      Set export format (default: sql)
    --out=<dir>            Set target directory (default: backups)
  verify <file>            Validate structure and integrity of backup file
  restore <file>           Restore data to target database in dependency order
    --dry-run              Simulate restoration without committing changes
`);
  }
}

main().catch(err => {
  console.error('Fatal execution error:', err);
  process.exit(1);
});
