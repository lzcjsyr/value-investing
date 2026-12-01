import { useTranslation } from '@nocobase/i18n/client';
import type { tableNote } from './table-notes-data.js';

type Note = NonNullable<ReturnType<typeof tableNote>>;

export function TableNotes({ note }: { note: Note }) {
  const { t } = useTranslation();
  const sections = [
    { title: t('tableNotes.outgoing'), references: note.outgoing, outgoing: true },
    { title: t('tableNotes.incoming'), references: note.incoming, outgoing: false },
  ];
  return <details className='research-record-description'>
    <summary>{t('tableNotes.title')}</summary>
    <div className='research-table-notes'>
      <p><strong>① {t('tableNotes.purpose')}：</strong>{note.purpose}</p>
      <p><strong>② {t('tableNotes.storage')}：</strong>{note.storage}</p>
      {sections.map(({ title, references, outgoing }) => {
        const heading = (outgoing ? '③ ' : '④ ') + title;
        const headers = outgoing
          ? ['fields', 'method', 'sourceGroup', 'sourcePage', 'sourceTab'] as const
          : ['group', 'page', 'tab', 'referenceFields'] as const;
        return <section key={title}>
          <h3>{heading}</h3>
          {references.length === 0 ? <p>{t('tableNotes.none')}</p> : <div className='research-reference-scroll'
            role='region' aria-label={heading} tabIndex={0}>
            <table aria-label={heading}>
              <thead><tr>{headers.map((header) => <th scope='col' key={header}>{t(`tableNotes.${header}`)}</th>)}</tr></thead>
              <tbody>{references.map(({ location, method, fields }) => {
                const path = [location.group || '—', location.page, location.tab ?? '—'];
                const cells = outgoing ? [fields, t(`tableNotes.${method}`), ...path]
                  : [...path, method === 'association' ? fields : `${fields}（${t(`tableNotes.${method}`)}）`];
                return <tr key={JSON.stringify([path, method, fields])}>{cells.map((cell, i) => <td key={headers[i]}>{cell}</td>)}</tr>;
              })}</tbody>
            </table>
          </div>}
        </section>;
      })}
      {note.remarks?.length ? <section>
        <h3>备注</h3>
        <ul>{note.remarks.map((remark) => <li key={remark}>{remark}</li>)}</ul>
      </section> : null}
    </div>
  </details>;
}
