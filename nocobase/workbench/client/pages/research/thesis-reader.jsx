import React, { useState } from 'react';

export function ThesisReader({ rows, used, refsByCode, Detail }) {
  const [selectedId, select] = useState(rows[0].id);
  const current = rows.find(row => row.id === selectedId) ?? rows[0];
  return <div className="thesis-workspace"><div className="thesis-layout">
    <div className="thesis-list">
      <table aria-label="核心论点"><thead><tr><th>编号</th><th>论点</th><th>裁决</th></tr></thead>
        <tbody>{rows.map(row => <tr key={row.id} data-selected={row.id === current.id} onClick={() => select(row.id)}>
          <td>{row.code}</td>
          <td><button type="button" aria-pressed={row.id === current.id} onClick={() => select(row.id)}>{row.title}</button></td>
          <td>{row.status || '未裁决'}{row.check_result === '已触发' && <small>需复核</small>}</td>
        </tr>)}</tbody>
      </table>
    </div>
    <section className="thesis-analysis" aria-label="所选论点分析" key={current.id}>
      <Detail x={current} used={used[current.code]} refs={refsByCode} />
    </section>
  </div></div>;
}
