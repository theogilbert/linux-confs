[pandas 2.3.3 documentation](../index.md) » [API reference](index.md) » Input/output

# Input/output

## Pickling

| [`read_pickle`](api/pandas.read_pickle.md#pandas.read_pickle)(filepath_or_buffer\[, ...\]) | Load pickled pandas object (or any object) from file. |
| --- | --- |
| [`DataFrame.to_pickle`](api/pandas.DataFrame.to_pickle.md#pandas.DataFrame.to_pickle)(path, \*\[, compression, ...\]) | Pickle (serialize) object to file. |

## Flat file

| [`read_table`](api/pandas.read_table.md#pandas.read_table)(filepath_or_buffer, \*\[, sep, ...\]) | Read general delimited file into DataFrame. |
| --- | --- |
| [`read_csv`](api/pandas.read_csv.md#pandas.read_csv)(filepath_or_buffer, \*\[, sep, ...\]) | Read a comma-separated values (csv) file into DataFrame. |
| [`DataFrame.to_csv`](api/pandas.DataFrame.to_csv.md#pandas.DataFrame.to_csv)(\[path_or_buf, sep, na_rep, ...\]) | Write object to a comma-separated values (csv) file. |
| [`read_fwf`](api/pandas.read_fwf.md#pandas.read_fwf)(filepath_or_buffer, \*\[, colspecs, ...\]) | Read a table of fixed-width formatted lines into DataFrame. |

## Clipboard

| [`read_clipboard`](api/pandas.read_clipboard.md#pandas.read_clipboard)(\[sep, dtype_backend\]) | Read text from clipboard and pass to [`read_csv()`](api/pandas.read_csv.md#pandas.read_csv). |
| --- | --- |
| [`DataFrame.to_clipboard`](api/pandas.DataFrame.to_clipboard.md#pandas.DataFrame.to_clipboard)(\*\[, excel, sep\]) | Copy object to the system clipboard. |

## Excel

| [`read_excel`](api/pandas.read_excel.md#pandas.read_excel)(io\[, sheet_name, header, names, ...\]) | Read an Excel file into a `pandas` `DataFrame`. |
| --- | --- |
| [`DataFrame.to_excel`](api/pandas.DataFrame.to_excel.md#pandas.DataFrame.to_excel)(excel_writer, \*\[, ...\]) | Write object to an Excel sheet. |
| [`ExcelFile`](api/pandas.ExcelFile.md#pandas.ExcelFile)(path_or_buffer\[, engine, ...\]) | Class for parsing tabular Excel sheets into DataFrame objects. |
| [`ExcelFile.book`](api/pandas.ExcelFile.book.md#pandas.ExcelFile.book) |  |
| [`ExcelFile.sheet_names`](api/pandas.ExcelFile.sheet_names.md#pandas.ExcelFile.sheet_names) |  |
| [`ExcelFile.parse`](api/pandas.ExcelFile.parse.md#pandas.ExcelFile.parse)(\[sheet_name, header, names, ...\]) | Parse specified sheet(s) into a DataFrame. |

| [`Styler.to_excel`](api/pandas.io.formats.style.Styler.to_excel.md#pandas.io.formats.style.Styler.to_excel)(excel_writer\[, sheet_name, ...\]) | Write Styler to an Excel sheet. |
| --- | --- |

| [`ExcelWriter`](api/pandas.ExcelWriter.md#pandas.ExcelWriter)(path\[, engine, date_format, ...\]) | Class for writing DataFrame objects into excel sheets. |
| --- | --- |

## JSON

| [`read_json`](api/pandas.read_json.md#pandas.read_json)(path_or_buf, \*\[, orient, typ, ...\]) | Convert a JSON string to pandas object. |
| --- | --- |
| [`json_normalize`](api/pandas.json_normalize.md#pandas.json_normalize)(data\[, record_path, meta, ...\]) | Normalize semi-structured JSON data into a flat table. |
| [`DataFrame.to_json`](api/pandas.DataFrame.to_json.md#pandas.DataFrame.to_json)(\[path_or_buf, orient, ...\]) | Convert the object to a JSON string. |

| [`build_table_schema`](api/pandas.io.json.build_table_schema.md#pandas.io.json.build_table_schema)(data\[, index, ...\]) | Create a Table schema from `data`. |
| --- | --- |

## HTML

| [`read_html`](api/pandas.read_html.md#pandas.read_html)(io, \*\[, match, flavor, header, ...\]) | Read HTML tables into a `list` of `DataFrame` objects. |
| --- | --- |
| [`DataFrame.to_html`](api/pandas.DataFrame.to_html.md#pandas.DataFrame.to_html)(\[buf, columns, col_space, ...\]) | Render a DataFrame as an HTML table. |

| [`Styler.to_html`](api/pandas.io.formats.style.Styler.to_html.md#pandas.io.formats.style.Styler.to_html)(\[buf, table_uuid, ...\]) | Write Styler to a file, buffer or string in HTML-CSS format. |
| --- | --- |

## XML

| [`read_xml`](api/pandas.read_xml.md#pandas.read_xml)(path_or_buffer, \*\[, xpath, ...\]) | Read XML document into a [`DataFrame`](api/pandas.DataFrame.md#pandas.DataFrame) object. |
| --- | --- |
| [`DataFrame.to_xml`](api/pandas.DataFrame.to_xml.md#pandas.DataFrame.to_xml)(\[path_or_buffer, index, ...\]) | Render a DataFrame to an XML document. |

## Latex

| [`DataFrame.to_latex`](api/pandas.DataFrame.to_latex.md#pandas.DataFrame.to_latex)(\[buf, columns, header, ...\]) | Render object to a LaTeX tabular, longtable, or nested table. |
| --- | --- |

| [`Styler.to_latex`](api/pandas.io.formats.style.Styler.to_latex.md#pandas.io.formats.style.Styler.to_latex)(\[buf, column_format, ...\]) | Write Styler to a file, buffer or string in LaTeX format. |
| --- | --- |

## HDFStore: PyTables (HDF5)

| [`read_hdf`](api/pandas.read_hdf.md#pandas.read_hdf)(path_or_buf\[, key, mode, errors, ...\]) | Read from the store, close it if we opened it. |
| --- | --- |
| [`HDFStore.put`](api/pandas.HDFStore.put.md#pandas.HDFStore.put)(key, value\[, format, index, ...\]) | Store object in HDFStore. |
| [`HDFStore.append`](api/pandas.HDFStore.append.md#pandas.HDFStore.append)(key, value\[, format, axes, ...\]) | Append to Table in file. |
| [`HDFStore.get`](api/pandas.HDFStore.get.md#pandas.HDFStore.get)(key) | Retrieve pandas object stored in file. |
| [`HDFStore.select`](api/pandas.HDFStore.select.md#pandas.HDFStore.select)(key\[, where, start, stop, ...\]) | Retrieve pandas object stored in file, optionally based on where criteria. |
| [`HDFStore.info`](api/pandas.HDFStore.info.md#pandas.HDFStore.info)() | Print detailed information on the store. |
| [`HDFStore.keys`](api/pandas.HDFStore.keys.md#pandas.HDFStore.keys)(\[include\]) | Return a list of keys corresponding to objects stored in HDFStore. |
| [`HDFStore.groups`](api/pandas.HDFStore.groups.md#pandas.HDFStore.groups)() | Return a list of all the top-level nodes. |
| [`HDFStore.walk`](api/pandas.HDFStore.walk.md#pandas.HDFStore.walk)(\[where\]) | Walk the pytables group hierarchy for pandas objects. |

> **Warning**
>
> One can store a subclass of [`DataFrame`](api/pandas.DataFrame.md#pandas.DataFrame) or [`Series`](api/pandas.Series.md#pandas.Series) to HDF5, but the type of the subclass is lost upon storing.

## Feather

| [`read_feather`](api/pandas.read_feather.md#pandas.read_feather)(path\[, columns, use_threads, ...\]) | Load a feather-format object from the file path. |
| --- | --- |
| [`DataFrame.to_feather`](api/pandas.DataFrame.to_feather.md#pandas.DataFrame.to_feather)(path, \*\*kwargs) | Write a DataFrame to the binary Feather format. |

## Parquet

| [`read_parquet`](api/pandas.read_parquet.md#pandas.read_parquet)(path\[, engine, columns, ...\]) | Load a parquet object from the file path, returning a DataFrame. |
| --- | --- |
| [`DataFrame.to_parquet`](api/pandas.DataFrame.to_parquet.md#pandas.DataFrame.to_parquet)(\[path, engine, ...\]) | Write a DataFrame to the binary parquet format. |

## ORC

| [`read_orc`](api/pandas.read_orc.md#pandas.read_orc)(path\[, columns, dtype_backend, ...\]) | Load an ORC object from the file path, returning a DataFrame. |
| --- | --- |
| [`DataFrame.to_orc`](api/pandas.DataFrame.to_orc.md#pandas.DataFrame.to_orc)(\[path, engine, index, ...\]) | Write a DataFrame to the ORC format. |

## SAS

| [`read_sas`](api/pandas.read_sas.md#pandas.read_sas)(filepath_or_buffer, \*\[, format, ...\]) | Read SAS files stored as either XPORT or SAS7BDAT format files. |
| --- | --- |

## SPSS

| [`read_spss`](api/pandas.read_spss.md#pandas.read_spss)(path\[, usecols, ...\]) | Load an SPSS file from the file path, returning a DataFrame. |
| --- | --- |

## SQL

| [`read_sql_table`](api/pandas.read_sql_table.md#pandas.read_sql_table)(table_name, con\[, schema, ...\]) | Read SQL database table into a DataFrame. |
| --- | --- |
| [`read_sql_query`](api/pandas.read_sql_query.md#pandas.read_sql_query)(sql, con\[, index_col, ...\]) | Read SQL query into a DataFrame. |
| [`read_sql`](api/pandas.read_sql.md#pandas.read_sql)(sql, con\[, index_col, ...\]) | Read SQL query or database table into a DataFrame. |
| [`DataFrame.to_sql`](api/pandas.DataFrame.to_sql.md#pandas.DataFrame.to_sql)(name, con, \*\[, schema, ...\]) | Write records stored in a DataFrame to a SQL database. |

## Google BigQuery

| [`read_gbq`](api/pandas.read_gbq.md#pandas.read_gbq)(query\[, project_id, index_col, ...\]) | (DEPRECATED) Load data from Google BigQuery. |
| --- | --- |

## STATA

| [`read_stata`](api/pandas.read_stata.md#pandas.read_stata)(filepath_or_buffer, \*\[, ...\]) | Read Stata file into DataFrame. |
| --- | --- |
| [`DataFrame.to_stata`](api/pandas.DataFrame.to_stata.md#pandas.DataFrame.to_stata)(path, \*\[, convert_dates, ...\]) | Export DataFrame object to Stata dta format. |

| [`StataReader.data_label`](api/pandas.io.stata.StataReader.data_label.md#pandas.io.stata.StataReader.data_label) | Return data label of Stata file. |
| --- | --- |
| [`StataReader.value_labels`](api/pandas.io.stata.StataReader.value_labels.md#pandas.io.stata.StataReader.value_labels)() | Return a nested dict associating each variable name to its value and label. |
| [`StataReader.variable_labels`](api/pandas.io.stata.StataReader.variable_labels.md#pandas.io.stata.StataReader.variable_labels)() | Return a dict associating each variable name with corresponding label. |
| [`StataWriter.write_file`](api/pandas.io.stata.StataWriter.write_file.md#pandas.io.stata.StataWriter.write_file)() | Export DataFrame object to Stata dta format. |
