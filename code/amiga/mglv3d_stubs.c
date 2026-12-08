/*
 * Two symbols a MiniGLV3D host program defines. ioq3 calls mglv3d_log()
 * (amiga_glimp.c, tr_main.c, tr_mesh.c), and the driver tags its log with
 * g_mglv3d_glquake_build_version. A minigl.library client links no driver
 * code, so both are stand-ins here: no logging, build tag 0.
 */
int g_mglv3d_glquake_build_version = 0;

void mglv3d_log(const char *msg)
{
}
