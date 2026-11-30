import { BUSINESS_NUMBER_PREFIX } from '@company/constants';
import { loadWorkspaceEnv } from '@company/config';
import bcrypt from 'bcryptjs';
import { assertDemoSeedEnabled, readDemoSeeds } from './demo-utils.js';
import { createDatabasePool, withTransaction } from './index.js';
import type { RowDataPacket } from 'mysql2/promise';

loadWorkspaceEnv();
const demoPassword = assertDemoSeedEnabled(process.env);
const adminUsername = process.env.ADMIN_USERNAME ?? 'admin';
const passwordHash = await bcrypt.hash(demoPassword, 12);
const pool = createDatabasePool({ multipleStatements: true });

try {
  await withTransaction(pool, async (connection) => {
    const [actors] = await connection.execute<
      (RowDataPacket & { id: string; is_demo_account: number })[]
    >(
      `SELECT CAST(id AS CHAR) AS id,
         username IN (
           'operator-001', 'operator-002', 'production-001', 'warehouse-001',
           'procurement-001', 'quality-001', 'other-inbound-001', 'other-outbound-001'
         ) AS is_demo_account
       FROM users
       WHERE username = ? AND status = 1 AND deleted_at IS NULL
       LIMIT 1
       FOR UPDATE`,
      [adminUsername],
    );
    const actor = actors[0];
    if (!actor) {
      throw new Error(
        '未找到启用的管理员账号。请先独立运行 pnpm db:bootstrap-admin，并将 ADMIN_USERNAME 设置为同一用户名。',
      );
    }
    if (actor.is_demo_account) {
      throw new Error('ADMIN_USERNAME 与演示账号重名。请使用独立初始化的管理员账号。');
    }
    await connection.query('SET @demo_actor_id = ?', [actor.id]);
    await connection.query('SET @demo_password_hash = ?', [passwordHash]);
    await connection.query('SET @demo_work_order_prefix = ?', [BUSINESS_NUMBER_PREFIX.work_order]);
    await connection.query('SET @demo_purchase_order_prefix = ?', [
      BUSINESS_NUMBER_PREFIX.purchase_order,
    ]);
    for (const seed of await readDemoSeeds()) {
      await connection.query(seed.sql);
      console.log(`已执行演示数据种子：${seed.name}`);
    }
  });
} finally {
  await pool.end();
}
