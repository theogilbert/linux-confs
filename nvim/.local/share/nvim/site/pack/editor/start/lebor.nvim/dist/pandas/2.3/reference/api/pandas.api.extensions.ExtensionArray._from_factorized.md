[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Extensions](../extensions.md) » [pandas.api.extensions.ExtensionArray](pandas.api.extensions.ExtensionArray.md) » pandas.api.extensions.ExtensionArray.\_from_factorized

# pandas.api.extensions.ExtensionArray.\_from_factorized

## `classmethod ExtensionArray._from_factorized(values, original)`

Reconstruct an ExtensionArray after factorization.

**Parameters:**

**values** : ndarray

An integer ndarray with the factorized values.

**original** : ExtensionArray

The original ExtensionArray that factorize was called on.

> **See also**
>
> **[`factorize`](pandas.api.extensions.ExtensionArray.factorize.md#pandas.api.extensions.ExtensionArray.factorize)**
>
> Top-level factorize method that dispatches here.
>
> **[`ExtensionArray.factorize`](pandas.api.extensions.ExtensionArray.factorize.md#pandas.api.extensions.ExtensionArray.factorize)**
>
> Encode the extension array as an enumerated type.

**Examples**

```python
>>> interv_arr = pd.arrays.IntervalArray([pd.Interval(0, 1),
...                                      pd.Interval(1, 5), pd.Interval(1, 5)])
>>> codes, uniques = pd.factorize(interv_arr)
>>> pd.arrays.IntervalArray._from_factorized(uniques, interv_arr)
<IntervalArray>
[(0, 1], (1, 5]]
Length: 2, dtype: interval[int64, right]
```
