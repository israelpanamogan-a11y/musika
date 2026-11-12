from pydantic import BaseModel


class PhotoOut(BaseModel):
    """Result of an upload or removal.

    ``photo_url`` is a server-relative public path (e.g.
    ``/uploads/photos/<user_id>/<uuid>.jpg``); the client resolves it against
    the API origin.
    """

    photo_url: str | None = None
