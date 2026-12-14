[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Input/output](../io.md) » pandas.read_clipboard

# pandas.read_clipboard

## `pandas.read_clipboard(sep='\\s+', dtype_backend=<no_default>, **kwargs)`

Read text from clipboard and pass to [`read_csv()`](pandas.read_csv.md#pandas.read_csv).

Parses clipboard contents similar to how CSV files are parsed using [`read_csv()`](pandas.read_csv.md#pandas.read_csv).

**Parameters:**

**sep** : str, default ‘\\s+’

A string or regex delimiter. The default of `'\\s+'` denotes one or more whitespace characters.

**dtype_backend** : {‘numpy_nullable’, ‘pyarrow’}, default ‘numpy_nullable’

Back-end data type applied to the resultant [`DataFrame`](pandas.DataFrame.md#pandas.DataFrame) (still experimental). Behaviour is as follows:

- `"numpy_nullable"`: returns nullable-dtype-backed [`DataFrame`](pandas.DataFrame.md#pandas.DataFrame) (default).
- `"pyarrow"`: returns pyarrow-backed nullable [`ArrowDtype`](pandas.ArrowDtype.md#pandas.ArrowDtype) DataFrame.

*Added in version 2.0.*

**\*\*kwargs**

See [`read_csv()`](pandas.read_csv.md#pandas.read_csv) for the full argument list.

**Returns:**

**DataFrame**

A parsed [`DataFrame`](pandas.DataFrame.md#pandas.DataFrame) object.

> **See also**
>
> **[`DataFrame.to_clipboard`](pandas.DataFrame.to_clipboard.md#pandas.DataFrame.to_clipboard)**
>
> Copy object to the system clipboard.
>
> **[`read_csv`](pandas.read_csv.md#pandas.read_csv)**
>
> Read a comma-separated values (csv) file into DataFrame.
>
> **[`read_fwf`](pandas.read_fwf.md#pandas.read_fwf)**
>
> Read a table of fixed-width formatted lines into DataFrame.

**Examples**

```python
>>> df = pd.DataFrame([[1, 2, 3], [4, 5, 6]], columns=['A', 'B', 'C'])
>>> df.to_clipboard()
>>> pd.read_clipboard()
     A  B  C
0    1  2  3
1    4  5  6
```
