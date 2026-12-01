import renderStatements from '../financial-statements.jsx';
import disclosures from '../financial-statement-disclosures.json';

export default function renderBlock(ctx) {
  return renderStatements(ctx, '01698.HK', disclosures);
}
