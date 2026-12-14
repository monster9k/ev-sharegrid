from __future__ import annotations


def port_code_order(column: str = "port_code") -> str:
    return (
        rf"substring({column} from '^\D*'), "
        rf"NULLIF(substring({column} from '\d+'), '')::numeric NULLS FIRST, {column}"
    )
