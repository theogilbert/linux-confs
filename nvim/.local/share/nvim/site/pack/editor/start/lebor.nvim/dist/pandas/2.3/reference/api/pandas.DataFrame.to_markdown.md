[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [DataFrame](../frame.md) » pandas.DataFrame.to_markdown

# pandas.DataFrame.to_markdown

## `DataFrame.to_markdown(buf=None, *, mode='wt', index=True, storage_options=None, **kwargs)`

Print DataFrame in Markdown-friendly format.

**Parameters:**

**buf** : str, Path or StringIO-like, optional, default None

Buffer to write to. If None, the output is returned as a string.

**mode** : str, optional

Mode in which file is opened, “wt” by default.

**index** : bool, optional, default True

Add index (row) labels.

**storage_options** : dict, optional

Extra options that make sense for a particular storage connection, e.g. host, port, username, password, etc. For HTTP(S) URLs the key-value pairs are forwarded to `urllib.request.Request` as header options. For other URLs (e.g. starting with “s3://”, and “gcs://”) the key-value pairs are forwarded to `fsspec.open`. Please see `fsspec` and `urllib` for more details, and for more examples on storage options refer [here](https://pandas.pydata.org/docs/user_guide/io.html?highlight=storage_options#reading-writing-remote-files).

**\*\*kwargs**

These parameters will be passed to [tabulate](https://pypi.org/project/tabulate).

**Returns:**

**str**

DataFrame in Markdown-friendly format.

**Notes**

Requires the [tabulate](https://pypi.org/project/tabulate) package.

**Examples**

```python
>>> df = pd.DataFrame(
...     data={"animal_1": ["elk", "pig"], "animal_2": ["dog", "quetzal"]}
... )
>>> print(df.to_markdown())
|    | animal_1   | animal_2   |
|---:|:-----------|:-----------|
|  0 | elk        | dog        |
|  1 | pig        | quetzal    |
```

Output markdown with a tabulate option.

```python
>>> print(df.to_markdown(tablefmt="grid"))
+----+------------+------------+
|    | animal_1   | animal_2   |
+====+============+============+
|  0 | elk        | dog        |
+----+------------+------------+
|  1 | pig        | quetzal    |
+----+------------+------------+
```
