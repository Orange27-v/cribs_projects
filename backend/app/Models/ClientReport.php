<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class ClientReport extends Model
{
    use HasFactory;

    protected $table = 'client_reports';

    protected $fillable = [
        'agent_id',
        'reported_user_id',
        'issue',
        'details',
        'status',
    ];
}
