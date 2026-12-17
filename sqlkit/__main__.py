from sqlkit.magic import connect, load_shop, table_counts

with connect() as connection:
    load_shop(connection)
    for table, rows in table_counts(connection):
        print(f"{table:<14}{rows:>6} rows")
print("The shop schema is ready.")
