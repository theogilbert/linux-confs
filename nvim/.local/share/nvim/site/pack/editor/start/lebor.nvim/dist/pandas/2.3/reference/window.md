[pandas 2.3.3 documentation](../index.md) » [API reference](index.md) » Window

# Window

`pandas.api.typing.Rolling` instances are returned by `.rolling` calls: [`pandas.DataFrame.rolling()`](api/pandas.DataFrame.rolling.md#pandas.DataFrame.rolling) and [`pandas.Series.rolling()`](api/pandas.Series.rolling.md#pandas.Series.rolling). `pandas.api.typing.Expanding` instances are returned by `.expanding` calls: [`pandas.DataFrame.expanding()`](api/pandas.DataFrame.expanding.md#pandas.DataFrame.expanding) and [`pandas.Series.expanding()`](api/pandas.Series.expanding.md#pandas.Series.expanding). `pandas.api.typing.ExponentialMovingWindow` instances are returned by `.ewm` calls: [`pandas.DataFrame.ewm()`](api/pandas.DataFrame.ewm.md#pandas.DataFrame.ewm) and [`pandas.Series.ewm()`](api/pandas.Series.ewm.md#pandas.Series.ewm).

## Rolling window functions

| [`Rolling.count`](api/pandas.core.window.rolling.Rolling.count.md#pandas.core.window.rolling.Rolling.count)(\[numeric_only\]) | Calculate the rolling count of non NaN observations. |
| --- | --- |
| [`Rolling.sum`](api/pandas.core.window.rolling.Rolling.sum.md#pandas.core.window.rolling.Rolling.sum)(\[numeric_only, engine, ...\]) | Calculate the rolling sum. |
| [`Rolling.mean`](api/pandas.core.window.rolling.Rolling.mean.md#pandas.core.window.rolling.Rolling.mean)(\[numeric_only, engine, ...\]) | Calculate the rolling mean. |
| [`Rolling.median`](api/pandas.core.window.rolling.Rolling.median.md#pandas.core.window.rolling.Rolling.median)(\[numeric_only, engine, ...\]) | Calculate the rolling median. |
| [`Rolling.var`](api/pandas.core.window.rolling.Rolling.var.md#pandas.core.window.rolling.Rolling.var)(\[ddof, numeric_only, engine, ...\]) | Calculate the rolling variance. |
| [`Rolling.std`](api/pandas.core.window.rolling.Rolling.std.md#pandas.core.window.rolling.Rolling.std)(\[ddof, numeric_only, engine, ...\]) | Calculate the rolling standard deviation. |
| [`Rolling.min`](api/pandas.core.window.rolling.Rolling.min.md#pandas.core.window.rolling.Rolling.min)(\[numeric_only, engine, ...\]) | Calculate the rolling minimum. |
| [`Rolling.max`](api/pandas.core.window.rolling.Rolling.max.md#pandas.core.window.rolling.Rolling.max)(\[numeric_only, engine, ...\]) | Calculate the rolling maximum. |
| [`Rolling.corr`](api/pandas.core.window.rolling.Rolling.corr.md#pandas.core.window.rolling.Rolling.corr)(\[other, pairwise, ddof, ...\]) | Calculate the rolling correlation. |
| [`Rolling.cov`](api/pandas.core.window.rolling.Rolling.cov.md#pandas.core.window.rolling.Rolling.cov)(\[other, pairwise, ddof, ...\]) | Calculate the rolling sample covariance. |
| [`Rolling.skew`](api/pandas.core.window.rolling.Rolling.skew.md#pandas.core.window.rolling.Rolling.skew)(\[numeric_only\]) | Calculate the rolling unbiased skewness. |
| [`Rolling.kurt`](api/pandas.core.window.rolling.Rolling.kurt.md#pandas.core.window.rolling.Rolling.kurt)(\[numeric_only\]) | Calculate the rolling Fisher's definition of kurtosis without bias. |
| [`Rolling.apply`](api/pandas.core.window.rolling.Rolling.apply.md#pandas.core.window.rolling.Rolling.apply)(func\[, raw, engine, ...\]) | Calculate the rolling custom aggregation function. |
| [`Rolling.aggregate`](api/pandas.core.window.rolling.Rolling.aggregate.md#pandas.core.window.rolling.Rolling.aggregate)(func, \*args, \*\*kwargs) | Aggregate using one or more operations over the specified axis. |
| [`Rolling.quantile`](api/pandas.core.window.rolling.Rolling.quantile.md#pandas.core.window.rolling.Rolling.quantile)(q\[, interpolation, ...\]) | Calculate the rolling quantile. |
| [`Rolling.sem`](api/pandas.core.window.rolling.Rolling.sem.md#pandas.core.window.rolling.Rolling.sem)(\[ddof, numeric_only\]) | Calculate the rolling standard error of mean. |
| [`Rolling.rank`](api/pandas.core.window.rolling.Rolling.rank.md#pandas.core.window.rolling.Rolling.rank)(\[method, ascending, pct, ...\]) | Calculate the rolling rank. |

## Weighted window functions

| [`Window.mean`](api/pandas.core.window.rolling.Window.mean.md#pandas.core.window.rolling.Window.mean)(\[numeric_only\]) | Calculate the rolling weighted window mean. |
| --- | --- |
| [`Window.sum`](api/pandas.core.window.rolling.Window.sum.md#pandas.core.window.rolling.Window.sum)(\[numeric_only\]) | Calculate the rolling weighted window sum. |
| [`Window.var`](api/pandas.core.window.rolling.Window.var.md#pandas.core.window.rolling.Window.var)(\[ddof, numeric_only\]) | Calculate the rolling weighted window variance. |
| [`Window.std`](api/pandas.core.window.rolling.Window.std.md#pandas.core.window.rolling.Window.std)(\[ddof, numeric_only\]) | Calculate the rolling weighted window standard deviation. |

## Expanding window functions

| [`Expanding.count`](api/pandas.core.window.expanding.Expanding.count.md#pandas.core.window.expanding.Expanding.count)(\[numeric_only\]) | Calculate the expanding count of non NaN observations. |
| --- | --- |
| [`Expanding.sum`](api/pandas.core.window.expanding.Expanding.sum.md#pandas.core.window.expanding.Expanding.sum)(\[numeric_only, engine, ...\]) | Calculate the expanding sum. |
| [`Expanding.mean`](api/pandas.core.window.expanding.Expanding.mean.md#pandas.core.window.expanding.Expanding.mean)(\[numeric_only, engine, ...\]) | Calculate the expanding mean. |
| [`Expanding.median`](api/pandas.core.window.expanding.Expanding.median.md#pandas.core.window.expanding.Expanding.median)(\[numeric_only, engine, ...\]) | Calculate the expanding median. |
| [`Expanding.var`](api/pandas.core.window.expanding.Expanding.var.md#pandas.core.window.expanding.Expanding.var)(\[ddof, numeric_only, engine, ...\]) | Calculate the expanding variance. |
| [`Expanding.std`](api/pandas.core.window.expanding.Expanding.std.md#pandas.core.window.expanding.Expanding.std)(\[ddof, numeric_only, engine, ...\]) | Calculate the expanding standard deviation. |
| [`Expanding.min`](api/pandas.core.window.expanding.Expanding.min.md#pandas.core.window.expanding.Expanding.min)(\[numeric_only, engine, ...\]) | Calculate the expanding minimum. |
| [`Expanding.max`](api/pandas.core.window.expanding.Expanding.max.md#pandas.core.window.expanding.Expanding.max)(\[numeric_only, engine, ...\]) | Calculate the expanding maximum. |
| [`Expanding.corr`](api/pandas.core.window.expanding.Expanding.corr.md#pandas.core.window.expanding.Expanding.corr)(\[other, pairwise, ddof, ...\]) | Calculate the expanding correlation. |
| [`Expanding.cov`](api/pandas.core.window.expanding.Expanding.cov.md#pandas.core.window.expanding.Expanding.cov)(\[other, pairwise, ddof, ...\]) | Calculate the expanding sample covariance. |
| [`Expanding.skew`](api/pandas.core.window.expanding.Expanding.skew.md#pandas.core.window.expanding.Expanding.skew)(\[numeric_only\]) | Calculate the expanding unbiased skewness. |
| [`Expanding.kurt`](api/pandas.core.window.expanding.Expanding.kurt.md#pandas.core.window.expanding.Expanding.kurt)(\[numeric_only\]) | Calculate the expanding Fisher's definition of kurtosis without bias. |
| [`Expanding.apply`](api/pandas.core.window.expanding.Expanding.apply.md#pandas.core.window.expanding.Expanding.apply)(func\[, raw, engine, ...\]) | Calculate the expanding custom aggregation function. |
| [`Expanding.aggregate`](api/pandas.core.window.expanding.Expanding.aggregate.md#pandas.core.window.expanding.Expanding.aggregate)(func, \*args, \*\*kwargs) | Aggregate using one or more operations over the specified axis. |
| [`Expanding.quantile`](api/pandas.core.window.expanding.Expanding.quantile.md#pandas.core.window.expanding.Expanding.quantile)(q\[, interpolation, ...\]) | Calculate the expanding quantile. |
| [`Expanding.sem`](api/pandas.core.window.expanding.Expanding.sem.md#pandas.core.window.expanding.Expanding.sem)(\[ddof, numeric_only\]) | Calculate the expanding standard error of mean. |
| [`Expanding.rank`](api/pandas.core.window.expanding.Expanding.rank.md#pandas.core.window.expanding.Expanding.rank)(\[method, ascending, pct, ...\]) | Calculate the expanding rank. |

## Exponentially-weighted window functions

| [`ExponentialMovingWindow.mean`](api/pandas.core.window.ewm.ExponentialMovingWindow.mean.md#pandas.core.window.ewm.ExponentialMovingWindow.mean)(\[numeric_only, ...\]) | Calculate the ewm (exponential weighted moment) mean. |
| --- | --- |
| [`ExponentialMovingWindow.sum`](api/pandas.core.window.ewm.ExponentialMovingWindow.sum.md#pandas.core.window.ewm.ExponentialMovingWindow.sum)(\[numeric_only, ...\]) | Calculate the ewm (exponential weighted moment) sum. |
| [`ExponentialMovingWindow.std`](api/pandas.core.window.ewm.ExponentialMovingWindow.std.md#pandas.core.window.ewm.ExponentialMovingWindow.std)(\[bias, numeric_only\]) | Calculate the ewm (exponential weighted moment) standard deviation. |
| [`ExponentialMovingWindow.var`](api/pandas.core.window.ewm.ExponentialMovingWindow.var.md#pandas.core.window.ewm.ExponentialMovingWindow.var)(\[bias, numeric_only\]) | Calculate the ewm (exponential weighted moment) variance. |
| [`ExponentialMovingWindow.corr`](api/pandas.core.window.ewm.ExponentialMovingWindow.corr.md#pandas.core.window.ewm.ExponentialMovingWindow.corr)(\[other, ...\]) | Calculate the ewm (exponential weighted moment) sample correlation. |
| [`ExponentialMovingWindow.cov`](api/pandas.core.window.ewm.ExponentialMovingWindow.cov.md#pandas.core.window.ewm.ExponentialMovingWindow.cov)(\[other, ...\]) | Calculate the ewm (exponential weighted moment) sample covariance. |

## Window indexer

Base class for defining custom window boundaries.

| [`api.indexers.BaseIndexer`](api/pandas.api.indexers.BaseIndexer.md#pandas.api.indexers.BaseIndexer)(\[index_array, ...\]) | Base class for window bounds calculations. |
| --- | --- |
| [`api.indexers.FixedForwardWindowIndexer`](api/pandas.api.indexers.FixedForwardWindowIndexer.md#pandas.api.indexers.FixedForwardWindowIndexer)(\[...\]) | Creates window boundaries for fixed-length windows that include the current row. |
| [`api.indexers.VariableOffsetWindowIndexer`](api/pandas.api.indexers.VariableOffsetWindowIndexer.md#pandas.api.indexers.VariableOffsetWindowIndexer)(\[...\]) | Calculate window boundaries based on a non-fixed offset such as a BusinessDay. |
