"""Keep report fields stable across AKShare's parameter and column renames."""

from inspect import signature


_HK_COLUMNS = {
    '报告期': 'REPORT_DATE',
    '报告期类型代码': 'DATE_TYPE_CODE',
    '项目代码': 'STD_ITEM_CODE',
    '项目名称': 'STD_ITEM_NAME',
    '金额': 'AMOUNT',
}
_US_COLUMNS = {'报告期': 'REPORT_DATE', '项目名称': 'ITEM_NAME', '金额': 'AMOUNT'}


def require_akshare():
    """按需导入 akshare。未安装时给出可执行的提示，而不是让整个模块导入失败。"""
    try:
        import akshare as ak
    except ModuleNotFoundError:
        raise SystemExit('需要安装 akshare 才能抓取线上财报：pip install akshare')
    return ak


def sina_report(code, statement):
    fetch = require_akshare().stock_financial_report_sina
    if 'stock' in signature(fetch).parameters:
        return fetch(stock=code, symbol=statement)
    return fetch(symbol=code, indicator=statement)


def eastmoney_report(code, statement, market):
    ak = require_akshare()
    if market == 'HK':
        fetch, period, columns = ak.stock_financial_hk_report_em, '报告期', _HK_COLUMNS
    else:
        fetch, period, columns = ak.stock_financial_us_report_em, '单季报', _US_COLUMNS
    if 'stock' in signature(fetch).parameters:
        return fetch(stock=code, symbol=statement, indicator=period)
    return fetch(symbol=code, indicator=statement, period=period).rename(columns=columns)
