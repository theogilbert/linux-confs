[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [DataFrame](../frame.md) » pandas.DataFrame.pad

# pandas.DataFrame.pad

## `DataFrame.pad(*, axis=None, inplace=False, limit=None, downcast=<no_default>)`

Fill NA/NaN values by propagating the last valid observation to next valid.

*Deprecated since version 2.0:* Series/DataFrame.pad is deprecated. Use Series/DataFrame.ffill instead.

**Returns:**

**Series/DataFrame or None**

Object with missing values filled or None if `inplace=True`.

**Examples**

Please see examples for [`DataFrame.ffill()`](pandas.DataFrame.ffill.md#pandas.DataFrame.ffill) or [`Series.ffill()`](pandas.Series.ffill.md#pandas.Series.ffill).
